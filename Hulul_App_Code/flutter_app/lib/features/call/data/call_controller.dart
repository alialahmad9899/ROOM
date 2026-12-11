import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;

import '../domain/call_rules.dart';
import 'call_backend.dart';
import 'call_media.dart';

/// Ring tones (own generated files in assets/sounds). An interface so tests
/// stay silent.
abstract class CallSounds {
  Future<void> ring(); // incoming, on the client's phone
  Future<void> ringback(); // the office hears "it rings"
  Future<void> stop();
}

class AssetCallSounds implements CallSounds {
  final _p = AudioPlayer();

  Future<void> _loop(String f) async {
    try {
      await _p.stop();
      await _p.setReleaseMode(ReleaseMode.loop);
      await _p.play(AssetSource('sounds/$f'));
    } catch (_) {}
  }

  @override
  Future<void> ring() => _loop('ring.wav');
  @override
  Future<void> ringback() => _loop('ringback.wav');
  @override
  Future<void> stop() async {
    try {
      await _p.stop();
    } catch (_) {}
  }

  Future<void> dispose() => _p.dispose();
}

/// Android: the screen goes dark when the phone is at the ear (proximity
/// sensor), like a normal call. MainActivity.kt, channel hulul/proximity.
class EarScreen {
  static const _ch = MethodChannel('hulul/proximity');
  static bool _on = false;

  static Future<void> set(bool on) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || on == _on) return;
    _on = on;
    try {
      await _ch.invokeMethod(on ? 'on' : 'off');
    } catch (_) {}
  }
}

/// One call from start to end. [incoming] = this phone is the called side
/// (client rung by the office, or office rung by a client). The screen only
/// draws [phase] and calls the buttons.
class CallController extends ChangeNotifier {
  CallController.outgoing({
    required this.backend,
    required this.media,
    required this.sounds,
    required String this._clientId,
    this.bookingId,
    DateTime Function()? now,
  })  : incoming = false,
        _now = now ?? DateTime.now;

  CallController.incoming({
    required this.backend,
    required this.media,
    required this.sounds,
    required String this._callId,
    DateTime Function()? now,
  })  : incoming = true,
        bookingId = null,
        _now = now ?? DateTime.now;

  final CallBackend backend;
  final CallMedia media;
  final CallSounds sounds;
  final bool incoming;
  final String? bookingId;
  final DateTime Function() _now;

  String? _clientId;
  String? _callId;
  CallInfo? _info;
  bool _answerApplied = false;

  CallPhase phase = CallPhase.preparing;
  CallEndReason? reason;
  DateTime? talkingSince;
  bool muted = false;
  bool speaker = false;
  bool dataSaver = false;

  /// Client's one-tap rating after the call: 1, -1 or null.
  int? rating;

  /// The call as the server knows it (name of the client for the office).
  CallInfo? get info => _info;

  StreamSubscription<CallInfo>? _watch;
  StreamSubscription<bool>? _conn;
  Timer? _ringTimer, _connectTimer, _dropTimer, _clock;
  bool _disposed = false;

  String? get callId => _callId;
  bool get live => phase != CallPhase.over;
  Duration get talked => talkingSince == null ? Duration.zero : _now().difference(talkingSince!);

  void _set(void Function() f) {
    if (_disposed) return;
    f();
    notifyListeners();
  }

  /// Office: open the mic, ring. Client: read the call, ring.
  Future<void> begin() => incoming ? _beginIncoming() : _beginOutgoing();

  Future<void> _beginOutgoing() async {
    final String offer;
    try {
      offer = await media.makeOffer();
    } catch (e) {
      return _finish(endReasonOfError(e) == CallEndReason.micDenied
          ? CallEndReason.micDenied
          : CallEndReason.failed);
    }
    if (!live) return;
    try {
      _callId = await backend.start(_clientId!, offer, bookingId: bookingId);
    } catch (e) {
      return _finish(endReasonOfError(e));
    }
    if (!live) {
      // Hung up while it was being placed.
      await backend.end(_callId!, 'missed');
      return;
    }
    _listen();
    _set(() => phase = CallPhase.ringing);
    unawaited(sounds.ringback());
    _ringTimer = Timer(ringTimeout, () {
      if (phase == CallPhase.ringing) _hang('missed', CallEndReason.missed);
    });
  }

  Future<void> _beginIncoming() async {
    final CallInfo? c;
    try {
      c = await backend.load(_callId!);
    } catch (_) {
      return _finish(CallEndReason.failed);
    }
    if (c == null) return _finish(CallEndReason.hungUp);
    _info = c;
    if (!c.ringingAt(_now())) {
      return _finish(c.status == CallStatus.ringing ? CallEndReason.missed : endReasonOf(c.status));
    }
    _listen();
    _set(() => phase = CallPhase.ringing);
    unawaited(sounds.ring());
    _ringTimer = Timer(ringTimeout - _now().difference(c.createdAt), () {
      if (phase == CallPhase.ringing) _hang('missed', CallEndReason.missed);
    });
  }

  void _listen() {
    _watch = backend.watch(_callId!, _onServer);
    _conn = media.connected.listen(_onConnection);
  }

  void _onServer(CallInfo c) {
    if (!live) return;
    _info = c;
    if (!isLive(c.status)) {
      // The other side ended it (or the server closed a stale ring).
      unawaited(_finish(c.status == CallStatus.ended && phase == CallPhase.ringing
          ? (incoming ? CallEndReason.missed : CallEndReason.declined)
          : endReasonOf(c.status)));
      return;
    }
    if (!incoming && c.status == CallStatus.active && c.answer != null && !_answerApplied) {
      _answerApplied = true;
      _ringTimer?.cancel();
      unawaited(sounds.stop());
      _set(() => phase = CallPhase.connecting);
      _syncEar();
      _startConnectTimer();
      media.acceptAnswer(c.answer!).catchError((_) => _hang('failed', CallEndReason.failed));
    }
  }

  void _onConnection(bool up) {
    if (!live) return;
    if (up) {
      _connectTimer?.cancel();
      _dropTimer?.cancel();
      _dropTimer = null; // a later drop gets its own grace time
      if (phase != CallPhase.talking) {
        _set(() {
          phase = CallPhase.talking;
          talkingSince ??= _now();
        });
        _clock ??= Timer.periodic(const Duration(seconds: 1), (_) => _set(() {}));
      }
    } else if (phase == CallPhase.talking) {
      _dropTimer ??= Timer(dropGrace, () => _hang('failed', CallEndReason.failed));
    }
  }

  void _startConnectTimer() {
    _connectTimer = Timer(connectTimeout, () {
      if (phase == CallPhase.connecting) _hang('failed', CallEndReason.failed);
    });
  }

  /// Client taps "answer".
  Future<void> accept() async {
    final c = _info;
    if (!incoming || phase != CallPhase.ringing || c == null) return;
    _ringTimer?.cancel();
    unawaited(sounds.stop());
    _set(() => phase = CallPhase.connecting);
    _syncEar();
    final String answer;
    try {
      answer = await media.makeAnswer(c.offer);
    } catch (e) {
      final r = endReasonOfError(e) == CallEndReason.micDenied
          ? CallEndReason.micDenied
          : CallEndReason.failed;
      return _hang('failed', r);
    }
    if (!live) return;
    try {
      await backend.answer(_callId!, answer);
    } catch (e) {
      return _finish(endReasonOfError(e));
    }
    _startConnectTimer();
  }

  /// Client taps "decline" while it rings.
  Future<void> decline() => _hang('declined', CallEndReason.declined);

  /// Red button. Ringing on the office side = nobody answered.
  Future<void> hangUp() {
    if (!incoming && phase == CallPhase.ringing) return _hang('missed', CallEndReason.hungUp);
    return _hang('ended', CallEndReason.hungUp);
  }

  Future<void> _hang(String how, CallEndReason r) async {
    if (!live) return;
    final id = _callId;
    // Tell the server first, so the other side stops at once.
    final told = id == null ? null : backend.end(id, how);
    await _finish(r);
    await told;
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await media.setMuted(muted);
    _set(() {});
  }

  Future<void> toggleSpeaker() async {
    speaker = !speaker;
    await media.setSpeaker(speaker);
    _syncEar();
    _set(() {});
  }

  Future<void> toggleDataSaver() async {
    dataSaver = !dataSaver;
    await media.setDataSaver(dataSaver);
    _set(() {});
  }

  /// Rated once, only after a call that really took place.
  bool get canRate => talkingSince != null && rating == null && _callId != null;

  Future<void> rate(int r) async {
    if (!canRate) return;
    _set(() => rating = r);
    try {
      await backend.rate(_callId!, r);
    } catch (_) {}
  }

  /// Dark screen at the ear only while talking on the earpiece.
  void _syncEar() => EarScreen.set(
      !speaker && (phase == CallPhase.connecting || phase == CallPhase.talking));

  Future<void> _finish(CallEndReason r) async {
    if (phase == CallPhase.over) return;
    _set(() {
      phase = CallPhase.over;
      reason = r;
    });
    _ringTimer?.cancel();
    _connectTimer?.cancel();
    _dropTimer?.cancel();
    _clock?.cancel();
    unawaited(EarScreen.set(false));
    await _watch?.cancel();
    await _conn?.cancel();
    await sounds.stop();
    await media.close();
  }

  @override
  void dispose() {
    // Leaving the screen ends a live call (never a call nobody can see).
    if (live) unawaited(_hang(incoming && phase == CallPhase.ringing ? 'declined' : 'ended', CallEndReason.hungUp));
    _disposed = true;
    super.dispose();
  }
}
