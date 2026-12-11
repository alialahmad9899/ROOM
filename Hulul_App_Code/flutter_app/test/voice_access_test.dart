import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/chat/data/voice_access.dart';

void main() {
  test('voice: free for everyone, but only after the first request (owner 2026-11-24)', () {
    expect(voiceUnlocked(requests: 0, bookings: 0, appointments: 0, interpreters: 0), isFalse);
    expect(voiceUnlocked(requests: 1, bookings: 0, appointments: 0, interpreters: 0), isTrue);
    expect(voiceUnlocked(requests: 0, bookings: 1, appointments: 0, interpreters: 0), isTrue);
    expect(voiceUnlocked(requests: 0, bookings: 0, appointments: 1, interpreters: 0), isTrue);
    expect(voiceUnlocked(requests: 0, bookings: 0, appointments: 0, interpreters: 1), isTrue);
  });
}
