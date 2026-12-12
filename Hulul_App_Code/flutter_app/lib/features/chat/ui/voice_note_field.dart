import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../domain/voice_rules.dart';
import 'voice_widgets.dart';

/// Round 11 (owner 2026-12-02): voice inside requests too, and recording
/// with ONE tap to start and ONE tap to stop (no holding the button).

/// A voice file name carries its length (`voice-TIME-SECONDSs.m4a`), so a
/// request line can show the player with the right time.
String voiceFileName(String original, int seconds) {
  final dot = original.lastIndexOf('.');
  final ext = dot < 0 ? 'm4a' : original.substring(dot + 1);
  return 'voice-${DateTime.now().millisecondsSinceEpoch}-${seconds}s.$ext';
}

final _voiceName = RegExp(r'^voice-\d+(?:-(\d+)s)?\.(m4a|webm|aac|ogg|mp3)$', caseSensitive: false);

/// Is this attachment a recorded voice note?
bool isVoiceFile(String name) => _voiceName.hasMatch(name);

/// Seconds stored in the name (0 = unknown).
int voiceSecondsOf(String name) => int.tryParse(_voiceName.firstMatch(name)?.group(1) ?? '') ?? 0;

/// A finished recording, not sent yet.
class RecordedVoice {
  const RecordedVoice(this.file, this.seconds);
  final PickedFile file;
  final int seconds;
}

/// Big "record by voice" button for forms: tap = start, tap = stop.
/// Shows the running time and a bin while recording.
class VoiceRecordButton extends ConsumerStatefulWidget {
  const VoiceRecordButton({super.key, required this.onDone, this.compact = false});

  final void Function(RecordedVoice voice) onDone;

  /// Round icon only (reply bars); otherwise a full-width button (forms).
  final bool compact;

  @override
  ConsumerState<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends ConsumerState<VoiceRecordButton> {
  VoiceEngine? _engine;
  Timer? _tick;
  int _ms = 0;
  bool _busy = false;

  bool get _recording => _engine != null;

  @override
  void dispose() {
    _tick?.cancel();
    final e = _engine;
    if (e != null) e.cancel().whenComplete(e.dispose).ignore();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy || _recording) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    _busy = true;
    final engine = ref.read(voiceEngineProvider)();
    if (!await engine.hasPermission()) {
      engine.dispose();
      _busy = false;
      messenger.showSnackBar(SnackBar(content: Text(t.chatMicDenied)));
      return;
    }
    await engine.start();
    _busy = false;
    if (!mounted) {
      await engine.cancel();
      engine.dispose();
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _engine = engine;
      _ms = 0;
    });
    _tick = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _ms += 200;
      if (_ms >= maxVoice.inMilliseconds) {
        _stop();
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _stop() async {
    final e = _engine;
    if (e == null || _busy) return;
    _busy = true;
    _tick?.cancel();
    final ms = _ms;
    setState(() => _engine = null);
    final file = await e.stop();
    e.dispose();
    _busy = false;
    if (!mounted) return;
    if (file == null || ms < minVoice.inMilliseconds) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).voiceTooShort)));
      return;
    }
    final secs = (ms / 1000).round().clamp(1, maxVoice.inSeconds);
    widget.onDone(RecordedVoice(PickedFile(voiceFileName(file.name, secs), file.bytes), secs));
  }

  Future<void> _cancel() async {
    final e = _engine;
    if (e == null) return;
    _tick?.cancel();
    setState(() => _engine = null);
    await e.cancel();
    e.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final clock = voiceClock(_ms ~/ 1000);
    const recordingColor = Color(0xFFB64F50);
    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_recording) ...[
            IconButton(
              key: const Key('voice-note-cancel'),
              tooltip: t.cancel,
              onPressed: _cancel,
              icon: const Icon(Icons.delete_outline_rounded, color: recordingColor),
            ),
            Text(
              clock,
              style: const TextStyle(
                color: recordingColor,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 7),
          ],
          Material(
            color: _recording ? recordingColor : HululDesign.clientRaised,
            shape: const CircleBorder(),
            child: InkWell(
              key: const Key('voice-note-button'),
              customBorder: const CircleBorder(),
              onTap: _recording ? _stop : _start,
              child: SizedBox(
                width: 47,
                height: 47,
                child: Icon(
                  _recording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: _recording ? Colors.white : HululDesign.clientPrimary,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Material(
      color: _recording ? const Color(0xFFF8E6E5) : HululDesign.clientSurface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        key: const Key('voice-note-button'),
        borderRadius: BorderRadius.circular(15),
        onTap: _recording ? _stop : _start,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _recording ? recordingColor : HululDesign.clientRaised,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  _recording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: _recording ? Colors.white : HululDesign.clientPrimary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  _recording ? t.voiceTapToStop(clock) : t.voiceTapToRecord,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                    color: _recording ? recordingColor : HululDesign.clientInk,
                    fontSize: 13,
                  ),
                ),
              ),
              if (_recording)
                IconButton(
                  key: const Key('voice-note-cancel'),
                  tooltip: t.cancel,
                  onPressed: _cancel,
                  icon: const Icon(Icons.delete_outline_rounded, color: recordingColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A recording waiting to be sent: time + bin.
class RecordedVoiceChip extends StatelessWidget {
  const RecordedVoiceChip({super.key, required this.voice, required this.onRemove});
  final RecordedVoice voice;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      key: const Key('voice-note-ready'),
      color: HululDesign.clientSuccessBg,
      borderColor: HululDesign.clientSuccessBg,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 5, 5),
      radius: HululDesign.radiusMedium,
      child: Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, color: HululDesign.clientSuccess),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              t.voiceReady(voiceClock(voice.seconds)),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: HululDesign.clientSuccess,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            key: const Key('voice-note-remove'),
            tooltip: t.cancel,
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB64F50)),
          ),
        ],
      ),
    );
  }
}

/// Saved voice notes inside a request line: one player each.
class VoiceFilesList extends StatelessWidget {
  const VoiceFilesList({super.key, required this.files, required this.mine});
  final List<Attachment> files;
  final bool mine;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final f in files)
          VoicePlayer(
            key: ValueKey('voice-${f.id}'),
            file: f,
            seconds: voiceSecondsOf(f.name),
            mine: mine,
            messageId: f.id,
          ),
      ]);
}
