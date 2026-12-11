import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/locale_controller.dart';

/// Consent for sensitive data (Art. 9 GDPR: health, residence, photos of
/// papers). Stored with the text version and the time (owner spec,
/// prototype hc_consents). Today on the device; later also on the server.
const consentVersion = '1.0 – 22.11.2026';

typedef SensitiveConsent = ({String version, DateTime givenAt});

class ConsentController extends Notifier<SensitiveConsent?> {
  static const _key = 'consents_v1';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  SensitiveConsent? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return null;
    final s = (jsonDecode(raw) as Map<String, dynamic>)['sensitive'] as Map<String, dynamic>?;
    if (s == null || s['withdrawnAt'] != null) return null;
    return (version: s['v'] as String, givenAt: DateTime.parse(s['at'] as String));
  }

  Future<void> give({DateTime? now}) async {
    final at = now ?? DateTime.now();
    await _prefs.setString(
        _key,
        jsonEncode({
          'sensitive': {'v': consentVersion, 'at': at.toIso8601String()},
        }));
    state = (version: consentVersion, givenAt: at);
  }

  /// Keeps a note that and when it was withdrawn (proof), not the data.
  Future<void> withdraw({DateTime? now}) async {
    final old = state;
    await _prefs.setString(
        _key,
        jsonEncode({
          'sensitive': {
            'v': old?.version ?? consentVersion,
            'at': (old?.givenAt ?? DateTime.now()).toIso8601String(),
            'withdrawnAt': (now ?? DateTime.now()).toIso8601String(),
          },
        }));
    state = null;
  }
}

final consentProvider =
    NotifierProvider<ConsentController, SensitiveConsent?>(ConsentController.new);

/// Terms + privacy accepted at sign-up (required), with version and time.
class TermsConsentController extends Notifier<DateTime?> {
  static const _key = 'consents_terms_v1';

  @override
  DateTime? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    return raw == null ? null : DateTime.tryParse((jsonDecode(raw) as Map)['at'] as String);
  }

  Future<void> give({DateTime? now}) async {
    final at = now ?? DateTime.now();
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode({'v': consentVersion, 'at': at.toIso8601String()}));
    state = at;
  }
}

final termsConsentProvider =
    NotifierProvider<TermsConsentController, DateTime?>(TermsConsentController.new);
