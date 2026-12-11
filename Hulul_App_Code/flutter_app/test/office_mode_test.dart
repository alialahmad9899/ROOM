import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/ui/request_detail_screen.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('office bar and "شوف كزبون"', skip: isAdminApp, (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => Column(children: [
              if (ref.watch(officeTestModeProvider)) const OfficeModeStrip(),
            ]),
          ),
        ),
      ),
    ));
    // Local build (no server): starts as a client.
    expect(c.read(officeTestModeProvider), isFalse);
    expect(find.byKey(const Key('office-strip')), findsNothing);

    c.read(officeTestModeProvider.notifier).set(true);
    await tester.pump();
    expect(find.text('إنت داخل كمكتب حلول. الملاحظة الداخلية ما بيشوفها الزبون.'), findsOneWidget);
    expect(find.textContaining('تجربة'), findsNothing);

    await tester.tap(find.byKey(const Key('office-strip-client')));
    await tester.pump();
    expect(c.read(officeTestModeProvider), isFalse);
    expect(find.byKey(const Key('office-strip')), findsNothing);
  });
}
