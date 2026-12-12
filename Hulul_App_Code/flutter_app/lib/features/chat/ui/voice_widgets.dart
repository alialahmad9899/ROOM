import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../call/data/active_call.dart';
import '../data/chat_repository.dart' show voicePlayedProvider;
import '../domain/voice_rules.dart';

/// The microphone behind the hold-to-record button. A small interface so
/// widget tests can use a fake (no real microphone in tests).
abstract interface class VoiceEngine {
  Future<bool> hasPermission();
  Future<void> start();

  /// Microphone level in dBFS (-160..0), a few times a second.
  Stream<double> get levels;

  Future<void> pause();
  Future<void> resume();

  /// Stops and returns the recording (null = nothing recorded).
  Future<PickedFile?> stop();
  Future<void> cancel();
  void dispose();
}

/// The real microphone (package record, already in the app).
class RecordVoiceEngine implements VoiceEngine {
  final _rec = AudioRecorder();
  bool _webm = false;

  @override
  Future<bool> hasPermission() => _rec.hasPermission();

  @override
  Future<void> start() async {
    _webm = kIsWeb && await _rec.isEncoderSupported(AudioEncoder.opus);
    final config = _webm
        ? const RecordConfig(
            encoder: AudioEncoder.opus,
            bitRate: 24000,
            sampleRate: 48000,
            numChannels: 1,
          )
        : const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 32000,
            sampleRate: 22050,
            numChannels: 1,
          );
    final path = kIsWeb
        ? ''
        : '${(await getTemporaryDirectory()).path}/voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _rec.start(config, path: path);
  }

  @override
  Stream<double> get levels => _rec
      .onAmplitudeChanged(const Duration(milliseconds: 120))
      .map((a) => a.current.isFinite ? a.current : -160.0);

  @override
  Future<PickedFile?> stop() async {
    final path = await _rec.stop();
    if (path == null) return null;
    final bytes = await XFile(path).readAsBytes();
    return PickedFile(
      'voice-${DateTime.now().millisecondsSinceEpoch}.${_webm ? 'webm' : 'm4a'}',
      bytes,
    );
  }

  @override
  Future<void> cancel() => _rec.cancel();

  @override
  Future<void> pause() => _rec.pause();

  @override
  Future<void> resume() => _rec.resume();

  @override
  void dispose() => _rec.dispose();
}

/// A new microphone for every recording.
final voiceEngineProvider = Provider<VoiceEngine Function()>((ref) => RecordVoiceEngine.new);

enum _Rec { idle, arming, locked, trashed }

const _voiceDanger = Color(0xFFB64F50);

/// The bottom bar of the chat, WhatsApp style (owner 2026-11-25): text
/// field + one round button. Text typed = send. Empty = microphone:
/// press and HOLD to record, let go = send, slide toward the field =
/// cancel (red bin), slide up = lock (hands free, then a send button).
/// A short tap only shows the hint. The button sits at the end of the row,
/// so in Arabic it is on the left, like WhatsApp in Arabic.
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({
    super.key,
    required this.field,
    required this.canSend,
    required this.onSend,
    required this.voiceReady,
    required this.onVoiceBlocked,
    required this.onVoice,
    this.enabled = true,
  });

  final Widget field;
  final bool canSend;
  final VoidCallback onSend;

  /// May this person record now (voice unlocked + consent given)?
  final bool Function() voiceReady;

  /// Shows why not (locked sheet or the consent question).
  final Future<void> Function() onVoiceBlocked;
  final void Function(PickedFile file, int seconds, String? wave) onVoice;
  final bool enabled;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {

  _Rec _rec = _Rec.idle;
  VoiceEngine? _engine;
  StreamSubscription<double>? _levelSub;
  final _levels = <double>[];
  Timer? _tick;
  int _ms = 0;
  bool _stopping = false;
  bool _paused = false;

  Future<void> _togglePause() async {
    final e = _engine;
    if (e == null || _stopping || _rec != _Rec.locked) return;
    final next = !_paused;
    setState(() => _paused = next);
    next ? await e.pause() : await e.resume();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _levelSub?.cancel();
    final e = _engine;
    if (e != null) {
      e.cancel().whenComplete(e.dispose).ignore();
    }
    super.dispose();
  }

  void _hint() {
    final t = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(t.voiceTooShort, key: const Key('voice-hold-hint')),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Round 11 (owner 2026-12-02): one tap starts, one tap stops and
  /// sends (no holding). The bin cancels.
  void _tapStart() {
    if (!widget.enabled || widget.canSend || _rec != _Rec.idle) return;
    // During a call the microphone belongs to the call.
    if (ActiveCall.instance.controller?.live ?? false) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).voiceOnCall)));
      return;
    }
    if (!widget.voiceReady()) {
      widget.onVoiceBlocked();
      return;
    }
    setState(() => _rec = _Rec.arming);
    _begin();
  }

  Future<void> _begin() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final engine = ref.read(voiceEngineProvider)();
    _engine = engine;
    _levels.clear();
    _ms = 0;
    _stopping = false;
    _paused = false;
    if (!await engine.hasPermission()) {
      messenger.showSnackBar(SnackBar(content: Text(t.chatMicDenied)));
      _reset();
      return;
    }
    await engine.start();
    if (!mounted || _rec == _Rec.idle) {
      // Finger already gone while the microphone started.
      await engine.cancel();
      engine.dispose();
      _engine = null;
      return;
    }
    HapticFeedback.mediumImpact();
    _levelSub = engine.levels.listen((v) {
      if (!_paused) _levels.add(v);
    }, onError: (_) {});
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_paused) return;
      _ms += 100;
      if (_ms >= maxVoice.inMilliseconds) {
        _finish();
      } else if (mounted) {
        setState(() {});
      }
    });
    if (_rec == _Rec.arming) setState(() => _rec = _Rec.locked);
  }

  void _reset() {
    _tick?.cancel();
    _levelSub?.cancel().ignore();
    _levelSub = null;
    if (mounted) setState(() => _rec = _Rec.idle);
  }

  /// Cancel: the red bin shows for a moment, nothing is sent.
  Future<void> _trash() async {
    if (_stopping) return;
    _stopping = true;
    _tick?.cancel();
    _levelSub?.cancel().ignore();
    _levelSub = null;
    HapticFeedback.heavyImpact();
    setState(() => _rec = _Rec.trashed);
    final e = _engine;
    _engine = null;
    if (e != null) {
      await e.cancel();
      e.dispose();
    }
    await Future<void>.delayed(const Duration(milliseconds: 650));
    _stopping = false;
    _reset();
  }

  Future<void> _finish() async {
    if (_stopping) return;
    _stopping = true;
    _tick?.cancel();
    // Not awaited: a finished level stream may never answer the cancel.
    _levelSub?.cancel().ignore();
    _levelSub = null;
    final e = _engine;
    _engine = null;
    final ms = _ms;
    final wave = waveFromLevels(_levels);
    setState(() => _rec = _Rec.idle);
    final file = await e?.stop();
    e?.dispose();
    _stopping = false;
    if (file == null || ms < minVoice.inMilliseconds) {
      if (mounted) _hint();
      return;
    }
    final secs = (ms / 1000).round();
    widget.onVoice(file, secs < 1 ? 1 : secs, wave);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locked = _rec == _Rec.locked || _rec == _Rec.arming;
    final Widget left = switch (_rec) {
      _Rec.locked => _LockedStrip(
        key: const Key('voice-locked-strip'),
        ms: _ms,
        levels: _levels,
        onCancel: _trash,
        cancelTip: t.cancel,
        paused: _paused,
        onPause: _togglePause,
        pauseTip: _paused ? t.voiceResume : t.voicePause,
      ),
      _Rec.trashed => const _TrashStrip(key: Key('voice-trash')),
      _ => widget.field,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: left),
          const SizedBox(width: 6),
          // Same place in the tree in every state, so the finger that
          // started recording keeps reaching this button.
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              if (locked || widget.canSend)
                _RoundButton(
                  key: Key(locked ? 'voice-send' : 'chat-send'),
                  icon: Icons.send,
                  tooltip: t.chatSend,
                  onTap: locked ? (_stopping || _rec == _Rec.arming ? null : _finish) : widget.onSend,
                )
              else
                _RoundButton(
                  key: const Key('chat-mic'),
                  icon: Icons.mic,
                  tooltip: t.voiceTapToRecord,
                  color: HululDesign.clientPrimary,
                  iconColor: Colors.white,
                  onTap: _tapStart,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color = HululDesign.clientPrimary,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          // The send arrow points the way the text runs (RTL in Arabic).
          child: Icon(icon, color: iconColor, size: 22),
        ),
      ),
    ),
  );
}

String _clockMs(int ms) => voiceClock(ms ~/ 1000);

/// While recording (one tap started it): bin, red dot, time, live bars.
class _LockedStrip extends StatelessWidget {
  const _LockedStrip({
    super.key,
    required this.ms,
    required this.levels,
    required this.onCancel,
    required this.cancelTip,
    required this.paused,
    required this.onPause,
    required this.pauseTip,
  });

  final bool paused;
  final VoidCallback onPause;
  final String pauseTip;

  final int ms;
  final List<double> levels;
  final VoidCallback onCancel;
  final String cancelTip;

  @override
  Widget build(BuildContext context) {
    final recent = levels.length > 28 ? levels.sublist(levels.length - 28) : levels;
    final bars = waveFromLevels(recent.isEmpty ? const [-60] : recent) ?? '';
    return _StripBox(
      child: Row(
        children: [
          IconButton(
            key: const Key('voice-cancel'),
            tooltip: cancelTip,
            onPressed: onCancel,
            icon: const Icon(Icons.delete_outline, color: _voiceDanger),
          ),
          if (paused) const Icon(Icons.pause, color: HululDesign.clientMuted, size: 16) else const _Blink(),
          const SizedBox(width: 8),
          Text(_clockMs(ms), style: _clockStyle),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 24,
              child: CustomPaint(
                painter: _WavePainter(
                  bars,
                  1,
                  _voiceDanger.withValues(alpha: .75),
                  _voiceDanger.withValues(alpha: .75),
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('voice-pause'),
            tooltip: pauseTip,
            onPressed: onPause,
            icon: Icon(paused ? Icons.mic : Icons.pause_circle_outline, color: HululDesign.clientPrimary),
          ),
        ],
      ),
    );
  }
}

class _TrashStrip extends StatefulWidget {
  const _TrashStrip({super.key});

  @override
  State<_TrashStrip> createState() => _TrashStripState();
}

class _TrashStripState extends State<_TrashStrip> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _StripBox(
    child: Row(
      children: [
        const SizedBox(width: 10),
        AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final v = _c.value;
            // A little shake, then the lid closes (scale down).
            final shake =
                (v < .5
                    ? (v * 20).floor().isEven
                          ? 1
                          : -1
                    : 0) *
                .18;
            return Transform.rotate(
              angle: shake,
              child: Transform.scale(scale: 1.2 - v * .3, child: child),
            );
          },
          child: const Icon(Icons.delete, color: _voiceDanger, size: 26),
        ),
      ],
    ),
  );
}

class _StripBox extends StatelessWidget {
  const _StripBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    decoration: BoxDecoration(
      color: HululDesign.clientSurface,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: HululDesign.clientLine),
    ),
    child: child,
  );
}

const _clockStyle = TextStyle(
  fontWeight: FontWeight.w700,
  fontSize: 13,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// The small pill above the button: lock + arrow up. Fills gold as the
/// finger slides up.
class _Blink extends StatefulWidget {
  const _Blink();

  @override
  State<_Blink> createState() => _BlinkState();
}

class _BlinkState extends State<_Blink> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _c,
    child: const Icon(Icons.fiber_manual_record, color: _voiceDanger, size: 16),
  );
}

/// Bars of a voice message; the played part in [on], the rest in [off].
class _WavePainter extends CustomPainter {
  _WavePainter(this.bars, this.progress, this.on, this.off);

  final String bars;
  final double progress;
  final Color on;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final n = bars.length;
    final step = size.width / n;
    final w = (step * .62).clamp(1.5, 4.0);
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final v = (bars.codeUnitAt(i) - 48).clamp(0, 9) / 9;
      final h = 3 + v * (size.height - 3);
      // Bars run with the reading direction: the canvas is mirrored for RTL
      // by the caller, so index 0 is always the start.
      final x = i * step + step / 2;
      paint
        ..color = (i + .5) / n <= progress ? on : off
        ..strokeWidth = w;
      canvas.drawLine(
        Offset(x, size.height / 2 - h / 2),
        Offset(x, size.height / 2 + h / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter o) =>
      o.bars != bars || o.progress != progress || o.on != on || o.off != off;
}

/// Play button + waveform + speed for a voice message in a bubble
/// (WhatsApp): tap the bars to jump, 1x / 1.5x / 2x, and a dot until the
/// other side's message was played on this phone.
class VoicePlayer extends ConsumerStatefulWidget {
  const VoicePlayer({
    super.key,
    required this.file,
    required this.seconds,
    required this.mine,
    required this.messageId,
    this.wave,
  });

  final Attachment file;
  final int seconds;
  final bool mine;
  final String messageId;
  final String? wave;

  @override
  ConsumerState<VoicePlayer> createState() => _VoicePlayerState();
}

const voiceRates = [1.0, 1.5, 2.0];

String rateLabel(double r) => '${r == r.roundToDouble() ? r.toInt() : r}×';

class _VoicePlayerState extends ConsumerState<VoicePlayer> {
  /// Only one voice message plays at a time (like WhatsApp).
  static _VoicePlayerState? _current;
  AudioPlayer? _player;
  final _subs = <StreamSubscription<Object?>>[];
  Duration _pos = Duration.zero;
  bool _playing = false;
  bool _loaded = false;
  int _rate = 0;

  AudioPlayer get _p {
    final existing = _player;
    if (existing != null) return existing;
    final p = AudioPlayer();
    _subs
      ..add(p.onPositionChanged.listen((v) => mounted ? setState(() => _pos = v) : null))
      ..add(
        p.onPlayerStateChanged.listen(
          (s) => mounted ? setState(() => _playing = s == PlayerState.playing) : null,
        ),
      )
      ..add(
        // Round 16: after the end the player releases its source (default
        // ReleaseMode), so the next tap must load it again - this was the
        // "plays, repeats, then does not open" bug.
        p.onPlayerComplete.listen((_) {
          _loaded = false;
          if (identical(_current, this)) _current = null;
          if (mounted) setState(() => _pos = Duration.zero);
        }),
      );
    return _player = p;
  }

  @override
  void dispose() {
    if (identical(_current, this)) _current = null;
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<bool> _load() async {
    if (_loaded) return true;
    final bytes = await ref.read(attachmentStoreProvider).read(widget.file.id);
    if (bytes == null) return false;
    await _p.setSource(BytesSource(bytes, mimeType: voiceMime(widget.file.name)));
    _loaded = true;
    return true;
  }

  Future<void> _toggle() async {
    if (_playing) return _p.pause();
    if (!widget.mine) ref.read(voicePlayedProvider.notifier).mark(widget.messageId);
    final other = _current;
    if (other != null && !identical(other, this)) {
      _current = null;
      await other._pauseQuietly();
    }
    if (!await _load()) return;
    _current = this;
    await _p.resume();
    await _p.setPlaybackRate(voiceRates[_rate]);
  }

  Future<void> _pauseQuietly() async {
    try {
      await _player?.pause();
    } catch (_) {}
  }

  Future<void> _nextRate() async {
    setState(() => _rate = (_rate + 1) % voiceRates.length);
    if (_player != null) await _p.setPlaybackRate(voiceRates[_rate]);
  }

  Future<void> _seek(double fraction) async {
    if (!await _load()) return;
    final to = Duration(milliseconds: (fraction * _totalMs).round());
    await _p.seek(to);
    if (mounted) setState(() => _pos = to);
  }

  int get _totalMs => (widget.seconds <= 0 ? 1 : widget.seconds) * 1000;

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    final foreground = mine ? Colors.white : HululDesign.clientInk;
    final played = mine || ref.watch(voicePlayedProvider).contains(widget.messageId);
    final started = _playing || _pos > Duration.zero;
    final shown = started ? _pos.inSeconds : widget.seconds;
    final bars = widget.wave ?? fallbackWave(widget.file.id);
    final progress = (_pos.inMilliseconds / _totalMs).clamp(0.0, 1.0);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final width = (screenWidth * .65 - 24).clamp(150.0, 218.0);
    final active = mine ? Colors.white : HululDesign.clientPrimary;

    return SizedBox(
      key: const Key('voice-pill'),
      width: width,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: _playing ? 'Pause voice message' : 'Play voice message',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('voice-play-${widget.file.id}'),
                customBorder: const CircleBorder(),
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    _playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                    color: active,
                    size: 34,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) {
                      final fraction =
                          (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
                      _seek(rtl ? 1 - fraction : fraction);
                    },
                    child: SizedBox(
                      height: 25,
                      width: constraints.maxWidth,
                      child: Transform.flip(
                        flipX: rtl,
                        child: CustomPaint(
                          key: ValueKey('voice-wave-${widget.messageId}'),
                          painter: _WavePainter(
                            bars,
                            progress,
                            active,
                            foreground.withValues(alpha: mine ? .46 : .28),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      voiceClock(shown),
                      style: TextStyle(
                        fontSize: 11,
                        color: foreground.withValues(alpha: .82),
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (!played) ...[
                      const SizedBox(width: 7),
                      Container(
                        key: ValueKey('voice-unplayed-${widget.messageId}'),
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (started) ...[
            const SizedBox(width: 7),
            Material(
              color: foreground.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: ValueKey('voice-speed-${widget.messageId}'),
                borderRadius: BorderRadius.circular(12),
                onTap: _nextRate,
                child: SizedBox(
                  width: 37,
                  height: 27,
                  child: Center(
                    child: Text(
                      rateLabel(voiceRates[_rate]),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
