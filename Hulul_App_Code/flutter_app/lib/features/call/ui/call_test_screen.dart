import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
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
      null => (t.callTestNetChecking, AppColors.muted),
      NetQuality.good => (t.callTestNetGood, AppColors.ok),
      NetQuality.ok => (t.callTestNetOk, AppColors.ok),
      NetQuality.weak => (t.callTestNetWeak, AppColors.error),
      NetQuality.none => (t.callTestNetNone, AppColors.error),
    };
    final (title, sub) = switch (_step) {
      _Step.idle => (t.callTestTitle, t.callTestHint),
      _Step.recording => (t.callTestSpeak, ''),
      _Step.playing => (t.callTestListen, ''),
      _Step.done => (t.callTestDone, t.callTestDoneSub),
      _Step.noMic => (t.callMicDenied, ''),
    };
    return Scaffold(
      appBar: AppBar(title: Text(t.callTestButton)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Column(children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: _step == _Step.recording ? AppColors.error : AppColors.primary,
                child: Icon(
                  _step == _Step.playing ? Icons.volume_up : Icons.mic,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(title,
                  key: const Key('call-test-title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.xl, fontWeight: FontWeight.w800)),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
              ],
              const SizedBox(height: 16),
              if (_step == _Step.recording)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _level,
                    minHeight: 12,
                    color: AppColors.ok,
                    backgroundColor: AppColors.line,
                  ),
                ),
              // No mic yet: after allowing it in the settings, try again.
              if (_step == _Step.idle || _step == _Step.done || _step == _Step.noMic)
                FilledButton.icon(
                  key: const Key('call-test-start'),
                  onPressed: _record,
                  icon: const Icon(Icons.mic),
                  label: Text(_step == _Step.done ? t.callTestAgain : t.callTestStart),
                ),
            ]),
          ),
          // Without a server (test build on the device) there is nothing to
          // measure: no wrong "no internet" line.
          if (serverConfigured || widget.measure != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.tile)),
            child: Row(children: [
              Icon(Icons.network_check, color: netColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(netText,
                    key: const Key('call-test-net'), style: TextStyle(color: netColor, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          ],
        ],
      ),
    );
  }
}
