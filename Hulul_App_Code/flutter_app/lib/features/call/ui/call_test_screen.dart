import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../chat/domain/voice_rules.dart' show voiceMime;
import '../../chat/ui/voice_widgets.dart' show RecordVoiceEngine, VoiceEngine;

/// How good the internet is for a call.
enum NetQuality { good, ok, weak, none }

NetQuality netQualityOf(Duration? roundTrip) {
  if (roundTrip == null) return NetQuality.none;
  if (roundTrip < const Duration(milliseconds: 700)) return NetQuality.good;
  if (roundTrip < const Duration(milliseconds: 1800)) return NetQuality.ok;
  return NetQuality.weak;
}

/// Time of one small question to our server (null = no answer).
Future<Duration?> measureServer() async {
  if (!serverConfigured) return null;
  final w = Stopwatch()..start();
  try {
    await sb.Supabase.instance.client
        .rpc('call_booking_now', params: {'p_client': sb.Supabase.instance.client.auth.currentUser?.id})
        .timeout(const Duration(seconds: 6));
    return w.elapsed;
  } catch (_) {
    return w.elapsed < const Duration(seconds: 6) ? w.elapsed : null;
  }
}

/// "جرّب صوتك" before a call consultation (like the Doctolib check): say a
/// sentence, hear it back, and see whether the internet is good enough.
/// Nothing leaves the phone except one tiny time check to our server.
class CallTestScreen extends StatefulWidget {
  const CallTestScreen({super.key, this.engine, this.play, this.measure});

  final VoiceEngine? engine;
  final Future<void> Function(List<int> bytes, String name)? play;
  final Future<Duration?> Function()? measure;

  @override
  State<CallTestScreen> createState() => _CallTestScreenState();
}

enum _Step { idle, recording, playing, done, noMic }

class _CallTestScreenState extends State<CallTestScreen> {
  late final VoiceEngine _e = widget.engine ?? RecordVoiceEngine();
  final _player = AudioPlayer();
  _Step _step = _Step.idle;
  double _level = 0;
  StreamSubscription<double>? _levels;
  NetQuality? _net;
  Timer? _stopTimer;

  static const _seconds = 4;

  @override
  void initState() {
    super.initState();
    (widget.measure ?? measureServer)().then((d) {
      if (mounted) setState(() => _net = netQualityOf(d));
    });
  }

  Future<void> _record() async {
    if (!await _e.hasPermission()) {
      setState(() => _step = _Step.noMic);
      return;
    }
    await _e.start();
    _levels = _e.levels.listen((db) {
      if (mounted) setState(() => _level = ((db + 50) / 50).clamp(0.0, 1.0));
    });
    setState(() => _step = _Step.recording);
    _stopTimer = Timer(const Duration(seconds: _seconds), _playBack);
  }

  Future<void> _playBack() async {
    unawaited(_levels?.cancel());
    final f = await _e.stop();
    if (!mounted) return;
    setState(() {
      _step = _Step.playing;
      _level = 0;
    });
    if (f != null) {
      try {
        if (widget.play != null) {
          await widget.play!(f.bytes, f.name);
        } else {
          await _player.play(BytesSource(f.bytes, mimeType: voiceMime(f.name)));
          await _player.onPlayerComplete.first.timeout(const Duration(seconds: _seconds + 3));
        }
      } catch (_) {}
    }
    if (mounted) setState(() => _step = _Step.done);
  }

  @override
  void dispose() {
    _stopTimer?.cancel();
    _levels?.cancel();
    _e.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (netText, netColor) = switch (_net) {
      null => (t.callTestNetChecking, HululDesign.clientMuted),
      NetQuality.good => (t.callTestNetGood, HululDesign.clientSuccess),
      NetQuality.ok => (t.callTestNetOk, HululDesign.clientPrimary),
      NetQuality.weak => (t.callTestNetWeak, HululDesign.clientWarning),
      NetQuality.none => (t.callTestNetNone, const Color(0xFFB64F50)),
    };
    final (title, sub) = switch (_step) {
      _Step.idle => (t.callTestTitle, t.callTestHint),
      _Step.recording => (t.callTestSpeak, ''),
      _Step.playing => (t.callTestListen, ''),
      _Step.done => (t.callTestDone, t.callTestDoneSub),
      _Step.noMic => (t.callMicDenied, ''),
    };
    final recording = _step == _Step.recording;
    final icon = _step == _Step.playing ? Icons.volume_up_rounded : Icons.mic_rounded;
    final introColor = recording ? const Color(0xFFB64F50) : HululDesign.clientPrimary;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.callTestButton, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 28),
        children: [
          Text(
            t.callTestTitle,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.callTestHint,
            style: const TextStyle(color: HululDesign.clientMuted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 20),
          HululPanel(
            padding: const EdgeInsets.all(22),
            radius: HululDesign.radiusLarge,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 94,
                  height: 94,
                  decoration: BoxDecoration(
                    color: introColor.withValues(alpha: .11),
                    shape: BoxShape.circle,
                    border: Border.all(color: introColor.withValues(alpha: .22), width: 1.5),
                  ),
                  child: Icon(icon, size: 43, color: introColor),
                ),
                const SizedBox(height: 19),
                Text(
                  title,
                  key: const Key('call-test-title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 20,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: HululDesign.clientMuted, fontSize: 13, height: 1.5),
                  ),
                ],
                if (recording) ...[
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: _level,
                      minHeight: 10,
                      color: introColor,
                      backgroundColor: HululDesign.clientRaised,
                    ),
                  ),
                ],
                if (_step == _Step.idle || _step == _Step.done || _step == _Step.noMic) ...[
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('call-test-start'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: _record,
                      icon: const Icon(Icons.mic_rounded),
                      label: Text(_step == _Step.done ? t.callTestAgain : t.callTestStart),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (serverConfigured || widget.measure != null) ...[
            const SizedBox(height: 14),
            HululPanel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: netColor.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.network_check_rounded, color: netColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      netText,
                      key: const Key('call-test-net'),
                      style: TextStyle(color: netColor, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                  HululStatusTag(
                    label: switch (_net) {
                      null => '…',
                      NetQuality.good => t.callTestNetGood,
                      NetQuality.ok => t.callTestNetOk,
                      NetQuality.weak => t.callTestNetWeak,
                      NetQuality.none => t.callTestNetNone,
                    },
                    foreground: netColor,
                    background: netColor.withValues(alpha: .10),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
