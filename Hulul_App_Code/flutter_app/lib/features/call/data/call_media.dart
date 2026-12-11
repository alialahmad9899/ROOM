import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../domain/call_rules.dart';

/// STUN helpers + (once the owner set up Cloudflare) relay passwords from
/// our Edge Function "turn". Never waits more than 3 s; on any problem the
/// call simply goes on with STUN only.
Future<List<Map<String, dynamic>>> loadIceServers() async {
  final base = iceServers();
  if (!serverConfigured) return base;
  try {
    final r = await sb.Supabase.instance.client.functions
        .invoke('turn')
        .timeout(const Duration(seconds: 3));
    final list = (r.data is Map ? r.data['iceServers'] : null) as List?;
    return [
      ...base,
      for (final s in list ?? const [])
        if (s is Map && s['urls'] != null && '${s['urls']}'.contains('turn'))
          {
            'urls': s['urls'],
            if (s['username'] != null) 'username': s['username'],
            if (s['credential'] != null) 'credential': s['credential'],
          },
    ];
  } catch (_) {
    return base;
  }
}

/// The voice part of a call. An interface so the screen can be tested
/// without a microphone.
abstract class CallMedia {
  /// Office: open the microphone and describe this side.
  Future<String> makeOffer();

  /// Client: open the microphone, read the office's description, describe
  /// this side.
  Future<String> makeAnswer(String offer);

  /// Office: the client's description arrived.
  Future<void> acceptAnswer(String answer);

  /// true = voice flows, false = connection lost or failed.
  Stream<bool> get connected;

  Future<void> setMuted(bool muted);
  Future<void> setSpeaker(bool on);

  /// Weak internet: cap the voice this phone sends ([dataSaverBitrate]).
  Future<void> setDataSaver(bool on);
  Future<void> close();
}

/// WebRTC (flutter_webrtc, MIT): voice goes straight from phone to phone,
/// encrypted (DTLS-SRTP). Nothing passes our server.
class WebRtcCallMedia implements CallMedia {
  RTCPeerConnection? _pc;
  MediaStream? _mic;
  RTCVideoRenderer? _out; // plays the other side in the browser
  final _connected = StreamController<bool>.broadcast();

  @override
  Stream<bool> get connected => _connected.stream;

  Future<RTCPeerConnection> _open() async {
    _mic = await navigator.mediaDevices.getUserMedia({
      'audio': {'echoCancellation': true, 'noiseSuppression': true, 'autoGainControl': true},
      'video': false,
    });
    final pc = await createPeerConnection({
      'iceServers': await loadIceServers(),
      'sdpSemantics': 'unified-plan',
    });
    for (final t in _mic!.getAudioTracks()) {
      await pc.addTrack(t, _mic!);
    }
    pc.onTrack = (e) async {
      if (!kIsWeb || e.streams.isEmpty) return;
      final r = _out ??= RTCVideoRenderer();
      await r.initialize();
      r.srcObject = e.streams.first;
    };
    pc.onConnectionState = (s) {
      if (_connected.isClosed) return;
      if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected) _connected.add(true);
      if (s == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
          s == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _connected.add(false);
      }
    };
    if (!kIsWeb) {
      // Like a phone call: earpiece first, speaker on a tap.
      unawaited(Helper.setSpeakerphoneOn(false).catchError((_) {}));
    }
    return _pc = pc;
  }

  /// Waits until the routes are collected (or [gatherTimeout]) and returns
  /// the full description with them.
  Future<String> _described(RTCPeerConnection pc) async {
    final done = Completer<void>();
    pc.onIceGatheringState = (s) {
      if (s == RTCIceGatheringState.RTCIceGatheringStateComplete && !done.isCompleted) done.complete();
    };
    if (pc.iceGatheringState == RTCIceGatheringState.RTCIceGatheringStateComplete) done.complete();
    await done.future.timeout(gatherTimeout, onTimeout: () {});
    final d = await pc.getLocalDescription();
    if (d?.sdp == null) throw StateError('no local description');
    return d!.sdp!;
  }

  @override
  Future<String> makeOffer() async {
    final pc = await _open();
    final o = await pc.createOffer({'offerToReceiveAudio': true, 'offerToReceiveVideo': false});
    await pc.setLocalDescription(o);
    return _described(pc);
  }

  @override
  Future<String> makeAnswer(String offer) async {
    final pc = await _open();
    await pc.setRemoteDescription(RTCSessionDescription(offer, 'offer'));
    final a = await pc.createAnswer({'offerToReceiveAudio': true, 'offerToReceiveVideo': false});
    await pc.setLocalDescription(a);
    return _described(pc);
  }

  @override
  Future<void> acceptAnswer(String answer) async {
    await _pc?.setRemoteDescription(RTCSessionDescription(answer, 'answer'));
  }

  @override
  Future<void> setMuted(bool muted) async {
    for (final t in _mic?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !muted;
    }
  }

  @override
  Future<void> setSpeaker(bool on) async {
    if (kIsWeb) return;
    try {
      await Helper.setSpeakerphoneOn(on);
    } catch (_) {}
  }

  @override
  Future<void> setDataSaver(bool on) async {
    try {
      for (final sender in await _pc?.getSenders() ?? const <RTCRtpSender>[]) {
        if (sender.track?.kind != 'audio') continue;
        final p = sender.parameters;
        final enc = p.encodings;
        if (enc == null || enc.isEmpty) {
          p.encodings = [RTCRtpEncoding(maxBitrate: on ? dataSaverBitrate : null)];
        } else {
          for (final e in enc) {
            e.maxBitrate = on ? dataSaverBitrate : null;
          }
        }
        await sender.setParameters(p);
      }
    } catch (_) {
      // Older phone without this: the call simply stays at normal quality.
    }
  }

  @override
  Future<void> close() async {
    try {
      for (final t in _mic?.getTracks() ?? const <MediaStreamTrack>[]) {
        await t.stop();
      }
      await _mic?.dispose();
      await _pc?.close();
      final r = _out;
      if (r != null) {
        r.srcObject = null;
        await r.dispose();
      }
    } catch (_) {}
    _pc = null;
    _mic = null;
    _out = null;
    if (!_connected.isClosed) await _connected.close();
  }
}
