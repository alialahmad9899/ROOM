import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hulul/features/subscription/ui/plans_screen.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('family price and yearly choice; subscribe = request to the office', (tester) async {
    // Tall window: the whole page is built (ListView builds lazily).
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PlansScreen(),
    )));
    String first() => tester.widget<Text>(find.byKey(const Key('first-pay'))).data!;
    expect(first(), contains('150')); // 3 months, 1 person
    await tester.tap(find.byKey(const Key('people-plus')));
    await tester.tap(find.byKey(const Key('people-plus')));
    await tester.pump();
    expect(first(), contains('210')); // 70 x 3
    await tester.tap(find.byKey(const Key('bill-yearly')));
    await tester.pump();
    expect(first(), contains('672'));
    // Payments not live: "بدي اشترك" sends a request to the office.
    // Owner 2026-12-11: disabled until the express-start box is ticked.
    FilledButton btn() => tester.widget<FilledButton>(find.byKey(const Key('plan-subscribe')));
    expect(btn().onPressed, isNull);
    await tester.tap(find.byKey(const Key('early-start-check')));
    await tester.pump();
    expect(btn().onPressed, isNotNull);
  });
}
