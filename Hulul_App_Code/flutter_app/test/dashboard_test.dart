import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/notifications/inbox.dart';
import 'package:hulul/features/office/data/announcements.dart';
import 'package:hulul/features/office/domain/office_reports.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/subscription/data/subscription_state.dart';
import 'package:hulul/features/subscription/domain/plan_rules.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 19 (owner 2026-12-09 "لوحة الإدارة أول"): announcements to all
/// clients, late work, money. Runs in both flavors.

final ar = AppLocalizationsAr();
final now = DateTime(2026, 12, 9, 12);

ServiceRequest req(String id, {required DateTime created, List<RequestEntry> entries = const [],
        RequestStatus status = RequestStatus.reviewing, String client = 'Ali'}) =>
    ServiceRequest(
      id: id,
      kind: RequestKind.letter,
      title: 'بوست',
      details: '',
      urgent: false,
      createdAt: created,
      entries: entries,
      status: status,
      agency: Agency.jobcenter,
      clientName: client,
    );

RequestEntry line(String id, EntryBy by, DateTime at, {String staff = '', int? cents, DateTime? paid}) =>
    RequestEntry(id: id, at: at, by: by, text: 'x', staff: staff, amountCents: cents, paidAt: paid);

void main() {
  // ---- 2) late work ------------------------------------------------------------
  test('late: client waits > 24 h; office answered or client must act = not late', () {
    final waiting = req('w', created: now.subtract(const Duration(hours: 30)));
    final answered = req('a', created: now.subtract(const Duration(hours: 30)), entries: [
      line('1', EntryBy.office, now.subtract(const Duration(hours: 29))),
    ]);
    final again = req('g', created: now.subtract(const Duration(days: 5)), entries: [
      line('1', EntryBy.office, now.subtract(const Duration(days: 4))),
      line('2', EntryBy.client, now.subtract(const Duration(hours: 50))),
      line('3', EntryBy.client, now.subtract(const Duration(hours: 26))),
    ]);
    final fresh = req('f', created: now.subtract(const Duration(hours: 3)));
    final done = req('d', created: now.subtract(const Duration(days: 3)), status: RequestStatus.done);
    final late = lateRequests([waiting, answered, again, fresh, done], now);
    expect(late.map((r) => r.id), ['g', 'w']); // longest wait first (50 h, then 30 h)
    expect(now.difference(waitingSince(again)!).inHours, 50);
  });

  test('first reply: average over the last 30 days; staff lines this month', () {
    final reqs = [
      req('1', created: now.subtract(const Duration(hours: 10)), entries: [
        line('a', EntryBy.office, now.subtract(const Duration(hours: 8)), staff: 'Sara'),
      ]),
      req('2', created: now.subtract(const Duration(hours: 10)), entries: [
        line('b', EntryBy.offer, now.subtract(const Duration(hours: 6)), staff: 'Sara'),
        line('c', EntryBy.office, now.subtract(const Duration(hours: 5)), staff: 'Malek'),
      ]),
      req('3', created: now.subtract(const Duration(days: 60)), entries: [
        line('d', EntryBy.office, now.subtract(const Duration(days: 50))),
      ]),
    ];
    expect(averageFirstReply(reqs, now), const Duration(hours: 3)); // (2 h + 4 h) / 2
    expect(averageFirstReply(const [], now), isNull);
    expect(staffWork(reqs, now), [('Sara', 2), ('Malek', 1)]);
  });

  // ---- 3) money ------------------------------------------------------------------
  test('money: payments of the month, CSV for the accountant', () {
    final r = req('p', created: now.subtract(const Duration(days: 2)), client: 'Müller "M"', entries: [
      line('o', EntryBy.offer, now.subtract(const Duration(days: 2)), cents: 4550, paid: now.subtract(const Duration(days: 1))),
      line('q', EntryBy.offer, now, cents: 999), // not paid
    ]);
    final b = Booking(
      id: 'b',
      mode: ConsultMode.office,
      minutes: 15,
      topic: ConsultTopic.values.first,
      start: now,
      priceEuro: 15,
      createdAt: now,
      status: BookingStatus.confirmed,
      payMethod: PayMethod.office,
      clientName: 'Sami',
      paidAt: now,
    );
    final cancelled = Booking(
        id: 'c', mode: ConsultMode.call, minutes: 30, topic: ConsultTopic.values.first, start: now,
        priceEuro: 25, createdAt: now, status: BookingStatus.cancelled, paidAt: now);
    final rows = monthPayments([r], [b, cancelled], 2026, 12);
    expect(rows.map((x) => x.cents), [4550, 1500]);
    expect(monthPayments([r], [b], 2026, 11), isEmpty);
    final csv = paymentsCsv(rows, 2026, 12);
    expect(csv, startsWith('Datum;Kunde;Leistung;Art;Zahlung;Betrag EUR'));
    expect(csv, contains('08.12.2026;"Müller ""M""";"بوست";Dienstleistung;online;45,50'));
    expect(csv, contains('Beratung;im Büro;15,00'));
    expect(csv, contains('Summe;60,50'));
  });

  test('subscriptions: active, family people, monthly income, leaving, unpaid', () {
    final s = summarizeSubscriptions([
      Subscription(people: 1, billing: Billing.monthly, status: 'active', paidUntil: now.add(const Duration(days: 20))),
      Subscription(people: 3, billing: Billing.yearly, status: 'active', paidUntil: now.add(const Duration(days: 200))),
      Subscription(people: 2, billing: Billing.monthly, status: 'cancelled', paidUntil: now.add(const Duration(days: 5))),
      const Subscription(people: 1, billing: Billing.monthly, status: 'unpaid'),
      Subscription(people: 1, billing: Billing.monthly, status: 'active', paidUntil: now.subtract(const Duration(days: 3))),
    ], now);
    expect(s.active, 2);
    expect(s.monthly, 1);
    expect(s.yearly, 1);
    expect(s.people, 4);
    expect(s.ending, 1);
    expect(s.unpaid, 2);
    expect(s.monthlyIncomeEuro, monthlyPrice(1) + (yearlyPrice(3) / 12).round()); // 50 + 56
  });

  // ---- 1) announcements ------------------------------------------------------------
  test('announcement: 14 days by default, or until the chosen day', () {
    final a = Announcement(id: '1', title: 't', body: 'b', createdAt: now);
    expect(a.activeOn(now.add(const Duration(days: 14))), isTrue);
    expect(a.activeOn(now.add(const Duration(days: 15))), isFalse);
    final b = Announcement(id: '2', title: 't', body: 'b', createdAt: now, until: DateTime(2026, 12, 10));
    expect(b.activeOn(DateTime(2026, 12, 10, 23)), isTrue);
    expect(b.activeOn(DateTime(2026, 12, 11)), isFalse);
    final items = inboxItems(const [], null, news: [a]);
    expect(items.single.kind, InboxKind.announcement);
    expect(items.single.route, '/news');
  });

  testWidgets('office writes an announcement -> the client home shows it, X closes it', (tester) async {
    final today = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'welcome_v1': true,
      'locale': 'ar',
      'requests_v1': jsonEncode([req('r', created: today.subtract(const Duration(days: 3))).toJson()]),
    });
    final p = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(p),
        placesProvider.overrideWith((ref) async => const []),
      ],
      child: const HululApp(),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    if (isAdminApp) {
      // The admin "اليوم": late tile + announce button, then send one.
      expect(find.text(ar.lateCount), findsOneWidget);
      router.push('/office-announce');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ann-send')));
      await tester.pumpAndSettle();
      expect(find.text(ar.required), findsNWidgets(2)); // both fields red, nothing sent
      await tester.enterText(find.byKey(const Key('ann-title')), 'المكتب مسكّر بالعطلة');
      await tester.enterText(find.byKey(const Key('ann-body')), 'من 24 لـ 27');
      await tester.tap(find.byKey(const Key('ann-send')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ann-confirm')));
      await tester.pumpAndSettle();
      expect(find.text(ar.annSent), findsOneWidget);
      expect(find.text('المكتب مسكّر بالعطلة'), findsOneWidget); // in the sent list
      router.push('/office-late');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('late-r')), findsOneWidget);
      router.push('/office-money');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('money-csv')), findsOneWidget);
    } else {
      await p.setString('announcements_v1', jsonEncode([
        Announcement(id: 'x', title: 'المكتب مسكّر بالعطلة', body: 'من 24 لـ 27', createdAt: today).toJson()
      ]));
      final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      c.invalidate(announcementsProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-announcement')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home-announcement-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-announcement')), findsNothing);
      // Still in the bell / news page.
      router.push('/news');
      await tester.pumpAndSettle();
      expect(find.text('المكتب مسكّر بالعطلة'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
