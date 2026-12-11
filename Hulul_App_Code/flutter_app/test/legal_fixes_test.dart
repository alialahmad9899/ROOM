import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/server_config.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/ui/offer_widgets.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/subscription/data/subscription_state.dart';
import 'package:hulul/features/subscription/domain/plan_rules.dart';
import 'package:hulul/features/subscription/ui/cancel_screen.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Legal fixes 2026-12-11 (owner decisions). Both flavors:
/// `flutter test` and `flutter test --dart-define=APP_FLAVOR=admin`.
Widget _app(SharedPreferences prefs, Widget home) => ProviderScope(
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
        home: home,
      ),
    );

void main() {
  group('cancelEffectiveDate (AGB 8, same rule as migration 0041)', () {
    final now = DateTime(2026, 3, 10, 14, 30);

    test('extraordinary: today', () {
      expect(
          cancelEffectiveDate(billing: Billing.monthly, now: now, extraordinary: true),
          DateTime(2026, 3, 10));
    });

    test('monthly inside the first 3 months: end of the current month', () {
      expect(
          cancelEffectiveDate(
              billing: Billing.monthly,
              now: now,
              paidUntil: DateTime(2026, 5, 20),
              startedAt: DateTime(2026, 2, 20)),
          DateTime(2026, 3, 31));
    });

    test('monthly after the minimum: end of the paid month', () {
      expect(
          cancelEffectiveDate(
              billing: Billing.monthly,
              now: now,
              paidUntil: DateTime(2026, 3, 25),
              startedAt: DateTime(2025, 11, 1)),
          DateTime(2026, 3, 25));
    });

    test('monthly, paid date already past: today, never earlier', () {
      expect(
          cancelEffectiveDate(
              billing: Billing.monthly,
              now: now,
              paidUntil: DateTime(2026, 3, 1),
              startedAt: DateTime(2025, 11, 1)),
          DateTime(2026, 3, 10));
    });

    test('monthly without any dates: end of the current month', () {
      expect(cancelEffectiveDate(billing: Billing.monthly, now: now), DateTime(2026, 3, 31));
    });

    test('yearly: the later of paid end and one month notice', () {
      expect(
          cancelEffectiveDate(billing: Billing.yearly, now: now, paidUntil: DateTime(2026, 9, 1)),
          DateTime(2026, 9, 1));
      expect(
          cancelEffectiveDate(billing: Billing.yearly, now: now, paidUntil: DateTime(2026, 3, 20)),
          DateTime(2026, 4, 10));
      expect(cancelEffectiveDate(billing: Billing.yearly, now: now), DateTime(2026, 4, 10));
    });

    test('one month notice from the 31st clamps to the short month', () {
      expect(
          cancelEffectiveDate(billing: Billing.yearly, now: DateTime(2026, 1, 31)),
          DateTime(2026, 2, 28));
    });
  });

  test('Subscription row reads the cancel columns (admin card, 0041)', () {
    final s = Subscription.fromRow({
      'people': 2,
      'billing': 'monthly',
      'status': 'active',
      'cancel_requested_at': '2026-03-10T12:00:00Z',
      'cancel_effective': '2026-03-31',
      'cancel_kind': 'ordinary',
    });
    expect(s.cancelled, isTrue);
    expect(s.cancelEffective, DateTime(2026, 3, 31));
    expect(Subscription.fromRow({'status': 'active'}).cancelled, isFalse);
  });

  test('legal.json parses and the old claims are gone', () {
    final raw = File('assets/legal/legal.json').readAsStringSync();
    final j = jsonDecode(raw) as Map<String, dynamic>;
    expect(j['version'], contains('11.12.2026'));
    expect(raw, isNot(contains('\u201eVertrag widerrufen\u201c')));
    expect(raw, isNot(contains('Adresse einrichten')));
    expect(raw, isNot(contains('nach Vertragsschluss')));
    expect(raw, contains('Verträge hier kündigen'));
    expect(raw, contains('Brevo'));
  });

  testWidgets('cancel page (no server): press records a receipt with date and time', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({SubscriberState.key: true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs, const CancelSubscriptionScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cancel-date')), findsOneWidget);
    // Extraordinary needs a reason.
    await tester.tap(find.byKey(const Key('cancel-extra')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cancel-now')));
    await tester.pump();
    expect(find.byKey(const Key('cancel-receipt')), findsNothing);
    await tester.tap(find.byKey(const Key('cancel-ordinary')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cancel-now')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cancel-receipt')), findsOneWidget);
    expect(find.byKey(const Key('cancel-receipt-at')), findsOneWidget);
    expect(prefs.getString(CancelReceiptState.key), isNotNull);
  });

  testWidgets('cancel page without a subscription: button disabled', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs, const CancelSubscriptionScreen()));
    await tester.pumpAndSettle();
    final b = tester.widget<FilledButton>(find.byKey(const Key('cancel-now')));
    expect(b.onPressed, isNull);
  });

  testWidgets('paid offer: pay button stays disabled until the early-start box is ticked',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final t0 = DateTime(2026, 12, 1);
    final offer = RequestEntry(id: 'o1', at: t0, by: EntryBy.offer, amountCents: 3000);
    final req = ServiceRequest(
      id: 'r',
      kind: RequestKind.values.first,
      title: 'x',
      details: '',
      urgent: false,
      createdAt: t0,
      entries: [offer],
    );
    await tester.pumpWidget(_app(prefs, Scaffold(body: SingleChildScrollView(
        child: OfferCard(request: req, offer: offer, office: false)))));
    await tester.pump();
    FilledButton pay() =>
        tester.widget<FilledButton>(find.byKey(const ValueKey('offer-online-o1')));
    expect(pay().onPressed, isNull);
    await tester.tap(find.byKey(const Key('early-start-check')));
    await tester.pump();
    expect(pay().onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('early-start-check')));
    await tester.pump();
    expect(pay().onPressed, isNull);
  }, skip: !paymentsLive); // the pay button only exists with --dart-define=PAYMENTS_LIVE=true
}
