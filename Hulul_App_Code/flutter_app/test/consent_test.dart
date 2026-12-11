import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/consents/consent_store.dart';
import 'package:hulul/features/consents/withdraw.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('consent: given with version and time, withdrawal keeps only the note', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    expect(c.read(consentProvider), isNull);
    await c.read(consentProvider.notifier).give(now: DateTime(2026, 11, 23, 10));
    expect(c.read(consentProvider)?.version, consentVersion);
    await c.read(consentProvider.notifier).withdraw(now: DateTime(2026, 11, 24));
    expect(c.read(consentProvider), isNull);
    final note = jsonDecode(prefs.getString('consents_v1')!) as Map<String, dynamic>;
    expect((note['sensitive'] as Map)['withdrawnAt'], startsWith('2026-11-24'));
  });

  test('withdrawal deletes papers and files, keeps text and requests', () async {
    SharedPreferences.setMockInitialValues({
      'wallet_v1': '[]',
      'wallet_family_v1': '[]',
      'wallet_card_v1': '{}',
      'file_v1_a': 'AAA',
      'file_v1_b': 'BBB',
      'chat_v1': jsonEncode([
        {'id': '1', 'text': 'مرحبا', 'files': [{'id': 'a'}], 'sentAt': '2026-11-23T10:00:00'},
        {'id': '2', 'text': '', 'voice': {'id': 'b'}, 'voiceSeconds': 5, 'sentAt': '2026-11-23T10:01:00'},
      ]),
      'requests_v1': jsonEncode([
        {'id': 'r', 'title': 'بوست', 'attachments': [{'id': 'a'}]},
      ]),
      'arrange_v1': jsonEncode([
        {'id': 'x', 'status': 'searching', 'referral': 'have', 'referralFile': {'id': 'a'}},
        {'id': 'y', 'status': 'searching', 'referralFile': null},
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    await deleteSensitiveData(prefs);
    expect(prefs.getKeys().where((k) => k.startsWith('file_v1_')), isEmpty);
    expect(prefs.containsKey('wallet_v1'), isFalse);
    expect(prefs.containsKey('wallet_family_v1'), isFalse);
    expect(prefs.containsKey('wallet_card_v1'), isFalse);
    final chat = jsonDecode(prefs.getString('chat_v1')!) as List;
    expect(chat.length, 1);
    expect((chat.single as Map)['text'], 'مرحبا');
    expect((chat.single as Map)['files'], isEmpty);
    final req = (jsonDecode(prefs.getString('requests_v1')!) as List).single as Map;
    expect(req['title'], 'بوست');
    expect(req['attachments'], isEmpty);
    final arr = jsonDecode(prefs.getString('arrange_v1')!) as List;
    expect((arr[0] as Map)['status'], 'waitingForDocuments');
    expect((arr[0] as Map)['referralFile'], isNull);
    expect((arr[1] as Map)['status'], 'searching');
  });
}
