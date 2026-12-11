import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/auth/staff_mfa.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class FakeMfa implements StaffMfa {
  String? factor;
  final verified = <String>[];
  @override
  Future<String?> verifiedFactor() async => factor;
  @override
  Future<TotpSetup> enroll() async =>
      const TotpSetup(factorId: 'f1', secret: 'ABCDEF', uri: 'otpauth://totp/Hulul:a?secret=ABCDEF');
  @override
  Future<void> verify(String factorId, String code) async {
    if (code != '123456') throw Exception('wrong');
    verified.add(factorId);
  }
}

Widget _app(FakeMfa fake) => ProviderScope(
      overrides: [staffMfaProvider.overrideWithValue(fake)],
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: StaffMfaPanel()),
      ),
    );

void main() {
  testWidgets('first time: activate, QR + key, wrong then right code', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fake = FakeMfa();
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mfa-code')), findsNothing);
    await tester.tap(find.byKey(const Key('mfa-start')));
    await tester.pumpAndSettle();
    expect(find.byType(QrBox), findsOneWidget);
    expect(find.text('ABCDEF'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('mfa-code')), '000000');
    await tester.ensureVisible(find.byKey(const Key('mfa-check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mfa-check')));
    await tester.pumpAndSettle();
    expect(fake.verified, isEmpty);
    await tester.enterText(find.byKey(const Key('mfa-code')), '123456');
    await tester.ensureVisible(find.byKey(const Key('mfa-check')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mfa-check')));
    await tester.pumpAndSettle();
    expect(fake.verified, ['f1']);
  });

  testWidgets('already set up: only the code', (tester) async {
    final fake = FakeMfa()..factor = 'f9';
    await tester.pumpWidget(_app(fake));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mfa-start')), findsNothing);
    await tester.enterText(find.byKey(const Key('mfa-code')), '123456');
    await tester.tap(find.byKey(const Key('mfa-check')));
    await tester.pumpAndSettle();
    expect(fake.verified, ['f9']);
  });
}
