import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/chat/ui/send_to_office.dart';
import 'package:hulul/features/interpret/ui/translators_screen.dart';

void main() {
  test('send to office: request first, subscriber -> chat, else ask', () {
    expect(directTarget(subscriber: false, requestId: 'r1'), isA<ToRequest>());
    expect(directTarget(subscriber: true, requestId: 'r1'), isA<ToRequest>());
    expect(directTarget(subscriber: true), isNull);
    expect(directTarget(subscriber: false), isNull);
  });

  test('translator search: the service word finds the offices (owner round 14)', () {
    const o = OpenTranslator(name: 'Azzo', plz: '04109', city: 'Leipzig', addr: '', web: '', phone: '');
    for (final q in ['مترجم', 'ترجمة', 'Übersetzer', 'dolmetscher', 'translator', 'Leipzig', '041']) {
      expect(o.matches(q), isTrue, reason: q);
    }
    expect(o.matches('Berlin'), isFalse);
    expect(isTranslatorWord('ab'), isFalse);
  });
}
