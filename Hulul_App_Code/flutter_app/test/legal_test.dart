import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/legal/legal_texts.dart';

void main() {
  final texts = LegalTexts.parse(File('assets/legal/legal.json').readAsStringSync());

  test('all four pages exist in German and Arabic', () {
    for (final d in LegalDoc.values) {
      expect(texts.blocks(d, 'de'), isNotEmpty, reason: '${d.name} de');
      expect(texts.blocks(d, 'ar'), isNotEmpty, reason: '${d.name} ar');
    }
    expect(texts.version, contains('1.5'));
  });

  test('subscription text says 1 office consultation (owner 2026-11-23)', () {
    final de = texts.blocks(LegalDoc.agb, 'de').map((b) => b.text).join('\n');
    final ar = texts.blocks(LegalDoc.agb, 'ar').map((b) => b.text).join('\n');
    expect(de, contains('je Person 1 Beratung im Büro'));
    expect(de, isNot(contains('2 Beratungen im Büro')));
    expect(ar, contains('استشارة وحدة بالمكتب'));
  });

  test('impressum names the office and the address', () {
    final de = texts.blocks(LegalDoc.impressum, 'de').map((b) => b.text).join('\n');
    expect(de, contains('Eisenbahnstr. 106'));
    expect(de, contains('04315 Leipzig'));
  });

  test('bold parts', () {
    expect(boldParts('a **b** c'), [('a ', false), ('b', true), (' c', false)]);
  });
}
