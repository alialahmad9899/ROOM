import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What happens when the sensitive-data consent is withdrawn (owner spec,
/// prototype): wallet, family files, "بطاقتي" and every stored photo/PDF/voice
/// are deleted. Chat text stays, files and voice go. Requests stay without
/// their files. A doctor appointment whose referral photo is gone waits for
/// the document again. Invoices (later, server) are kept for 8 years.
Future<void> deleteSensitiveData(SharedPreferences prefs) async {
  for (final k in prefs.getKeys().toList()) {
    if (k.startsWith('file_v1_')) await prefs.remove(k);
  }
  for (final k in ['wallet_v1', 'wallet_family_v1', 'wallet_card_v1', 'wallet_expiry_v1']) {
    await prefs.remove(k);
  }

  List<Map<String, dynamic>> read(String key) {
    final raw = prefs.getString(key);
    return raw == null ? [] : (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> write(String key, List<Map<String, dynamic>> v) =>
      prefs.setString(key, jsonEncode(v));

  if (prefs.containsKey('chat_v1')) {
    await write('chat_v1', [
      for (final m in read('chat_v1'))
        if ((m['text'] as String? ?? '').trim().isNotEmpty)
          {...m, 'files': <Object>[], 'voice': null, 'voiceSeconds': 0},
    ]);
  }
  if (prefs.containsKey('requests_v1')) {
    await write('requests_v1', [
      for (final r in read('requests_v1')) {...r, 'attachments': <Object>[]},
    ]);
  }
  if (prefs.containsKey('arrange_v1')) {
    await write('arrange_v1', [
      for (final a in read('arrange_v1'))
        a['referralFile'] == null
            ? a
            : {
                ...a,
                'referralFile': null,
                if (a['status'] == 'searching') 'status': 'waitingForDocuments',
                'referral': 'later',
              },
    ]);
  }
}
