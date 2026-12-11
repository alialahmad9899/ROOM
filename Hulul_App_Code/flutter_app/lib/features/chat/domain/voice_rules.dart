import '../../../core/format.dart';

/// Voice messages (owner spec): WhatsApp-like, at most 3 minutes.
/// Free for everyone after the first service request (owner 2026-11-24,
/// see data/voice_access.dart); text, photos and files always.
const maxVoice = Duration(minutes: 3);

/// Shorter than this = a slip of the finger, not sent.
const minVoice = Duration(seconds: 1);

/// "1:05" with digits 0-9.
String voiceClock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return westernDigits('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}');
}

/// Mime type from the stored file name (web records webm/opus, phones m4a).
String voiceMime(String name) => name.endsWith('.webm') ? 'audio/webm' : 'audio/mp4';

/// Bars of a voice bubble.
const waveBars = 36;

/// Keeps a stored wave only when it is digits 0-9 (at most 64 bars).
String? cleanWave(String? w) => w != null && RegExp(r'^[0-9]{1,64}$').hasMatch(w) ? w : null;

/// Microphone levels (dBFS, -160..0) -> [waveBars] digits 0-9.
/// Quiet room = low bars, speech = tall ones.
String? waveFromLevels(List<double> dbfs) {
  if (dbfs.isEmpty) return null;
  final out = StringBuffer();
  for (var i = 0; i < waveBars; i++) {
    final a = i * dbfs.length ~/ waveBars;
    var b = (i + 1) * dbfs.length ~/ waveBars;
    if (b <= a) b = a + 1;
    var peak = -160.0;
    for (var j = a; j < b && j < dbfs.length; j++) {
      if (dbfs[j] > peak) peak = dbfs[j];
    }
    final v = ((peak + 50) / 45).clamp(0.0, 1.0);
    out.write((v * 9).round());
  }
  return out.toString();
}

/// Messages without a stored wave (old ones, or the server before 0021):
/// a stable made-up wave from the file id, the same bars on every phone.
String fallbackWave(String seed) {
  var h = 0x811c9dc5;
  for (final c in seed.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  final out = StringBuffer();
  for (var i = 0; i < waveBars; i++) {
    h = (h * 1103515245 + 12345) & 0x7fffffff;
    out.write(2 + (h >> 16) % 6);
  }
  return out.toString();
}
