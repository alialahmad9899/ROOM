import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/share_link.dart';
import 'package:hulul/features/providers/ui/partner_profile_screen.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _screen(String code, {required bool approved}) async {
  SharedPreferences.setMockInitialValues({
    'provider_app_v1': jsonEncode({
      'kind': 'translator',
      'name': 'Ali Hassan',
      'languages': ['ar', 'de'],
      'plz': '04315',
      'phone': '0176 1234567',
      'about': '',
      'createdAt': '2026-11-20T10:00:00.000',
      'city': 'Leipzig',
      'sworn': true,
      'code': 'ALI-4821',
      'status': approved ? 'approved' : 'pending',
      'decidedAt': approved ? '2026-11-23T10:00:00.000' : null,
    }),
  });
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: PartnerProfileScreen(code: code),
    ),
  );
}

void main() {
  test('share link uses Hulul website', () {
    expect(partnerLink('ali-4821').toString(), 'https://hulul.de/t/ALI-4821');
  });

  testWidgets('shared link opens the approved translator, any spelling of the code', (tester) async {
    await tester.pumpWidget(await _screen('ali4821', approved: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-name')), findsOneWidget);
    expect(find.text('Ali Hassan'), findsOneWidget);
    // Round 13: no "ask the office"; the client contacts directly.
    expect(find.byKey(const Key('profile-ask')), findsNothing);
  });

  testWidgets('not approved = not shown', (tester) async {
    await tester.pumpWidget(await _screen('ALI-4821', approved: false));
    await tester.pumpAndSettle();
    expect(find.text('Ali Hassan'), findsNothing);
  });
}
