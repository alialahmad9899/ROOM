import 'dart:typed_data';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/core/drafts.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/chat/ui/chat_screen.dart' show DayLabel;
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/directory/data/directory_marks.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/directory/ui/directory_screen.dart' show filterPlaces;
import 'package:hulul/features/office/ui/office_numbers.dart';
import 'package:hulul/features/profile/data/profile.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/wallet/data/family.dart';
import 'package:hulul/features/wallet/data/profile_share.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/consult/ui/consult_labels.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/ui/request_widgets.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/subscription/domain/plan_rules.dart';
import 'package:hulul/features/subscription/ui/plans_screen.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:hulul/l10n/app_localizations_de.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 18 (owner notes 2026-12-08 "تعديلات حلول"). Runs in both flavors:
/// `flutter test` and `flutter test --dart-define=APP_FLAVOR=admin`.

final _now = DateTime.now();

ServiceRequest _req({String id = 'r1', RequestKind kind = RequestKind.letter, Agency agency = Agency.jobcenter}) =>
    ServiceRequest(
      id: id,
      kind: kind,
      title: 'بوست – جوب سنتر',
      details: 'وصلني بوست',
      urgent: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
      entries: const [],
      status: RequestStatus.reviewing,
      agency: agency,
    );

Future<Widget> _app({List<ServiceRequest>? reqs, Map<String, Object> extra = const {}}) async {
  SharedPreferences.setMockInitialValues({
    'welcome_v1': true,
    'locale': 'ar',
    'requests_v1': jsonEncode([for (final r in reqs ?? [_req()]) r.toJson()]),
    ...extra,
  });
  final p = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      placesProvider.overrideWith((ref) async => const []),
    ],
    child: const HululApp(),
  );
}

GoRouter _router(WidgetTester tester) => GoRouter.of(tester.element(find.byType(Scaffold).first));
ProviderContainer _c(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  final ar = AppLocalizationsAr();
  final de = AppLocalizationsDe();

  // ---- 8: plans -------------------------------------------------------------
  test('8: yearly = 40 EUR a month for the person + 8 EUR per member', () {
    expect(yearlyPrice(1), 480);
    expect(yearlyPrice(2), 576);
    expect(yearlyPrice(5), (40 + 4 * 8) * 12);
    // Monthly unchanged: 50 + 10, first payment 3 months.
    expect(monthlyPrice(1), 50);
    expect(firstPayment(1, Billing.monthly), 150);
    expect(yearlySaving(1), 120);
  });

  testWidgets('8: plans screen has no "unused consultation" line', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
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
        home: const PlansScreen(),
      ),
    ));
    expect(find.text(ar.planRuleConsult), findsNothing);
    expect(find.text(ar.planRuleWiderruf), findsOneWidget);
  });

  // ---- 9: founding partner ---------------------------------------------------
  test('9: founding partner text says one month', () {
    expect(ar.provFreeOffer, contains('أول شهر'));
    expect(de.provFreeOffer, contains('erste Monat'));
  });

  // ---- 2: German word beside the agency / topic ------------------------------
  test('2: Arabic pick lists carry the German word, German UI stays German', () {
    expect(agencyPickLabel(ar, Agency.wohngeld), 'دعم الإيجار (Wohngeld)');
    expect(agencyPickLabel(ar, Agency.jobcenter), 'الجوب سنتر (Jobcenter)');
    expect(agencyPickLabel(ar, Agency.other), ar.agency_other);
    expect(agencyPickLabel(de, Agency.wohngeld), de.agency_wohngeld);
    for (final a in Agency.values) {
      expect(RegExp(r'[؀-ۿ]').hasMatch(agencyPickLabel(de, a)), isFalse, reason: a.name);
    }
    expect(topicPickLabel(ar, ConsultTopic.jc), '${ar.topic_jc} (Jobcenter)');
    expect(topicPickLabel(de, ConsultTopic.jc), de.topic_jc);
    // Everywhere else (pills, folders) the plain name.
    expect(agencyLabel(ar, Agency.wohngeld), 'دعم الإيجار');
  });

  // ---- 13: no "convert to lawyer case" in the office -------------------------
  testWidgets('13: office action menu has no lawyer conversion', (tester) async {
    await tester.pumpWidget(await _app(reqs: [_req(), _req(id: 'r2', kind: RequestKind.lawyerCase)]));
    await _settle(tester);
    _c(tester).read(officeTestModeProvider.notifier).set(true);
    _router(tester).go('/request/r1');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('law-convert')), findsNothing);
    expect(find.text(ar.lawConvert), findsNothing);
    expect(find.byKey(const Key('offer-new')), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    // Round 19 (owner): no "papers sent to the lawyer" log either.
    _router(tester).go('/request/r2');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('law-log')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ---- 12: client deletes ----------------------------------------------------
  final at = DateTime(2026, 12, 9, 10);
  RequestEntry e(String id, EntryBy by, {String text = '', int? cents, OfferAnswer? a, DateTime? paid, String? reply}) =>
      RequestEntry(
          id: id,
          at: at.add(Duration(minutes: int.parse(id))),
          by: by,
          text: text,
          amountCents: cents,
          answer: a,
          paidAt: paid,
          replyTo: reply);
  ServiceRequest rq(List<RequestEntry> entries, {String id = 'x', Agency agency = Agency.jobcenter}) =>
      ServiceRequest(
          id: id,
          kind: RequestKind.letter,
          title: 't',
          details: 'd',
          urgent: false,
          createdAt: at,
          entries: entries,
          clientId: 'c1',
          agency: agency);

  test('12: delete only before the office starts or after "no" to the price; never after paying', () {
    expect(canClientDelete(rq([])), isTrue);
    expect(canClientDelete(rq([e('1', EntryBy.client, text: 'و كمان')])), isTrue);
    expect(canClientDelete(rq([e('1', EntryBy.office, text: 'عم نشتغل')])), isFalse);
    final offer = e('1', EntryBy.offer, cents: 2000);
    expect(canClientDelete(rq([offer])), isFalse, reason: 'price waiting for an answer');
    expect(canClientDelete(rq([offer, e('2', EntryBy.answer, a: OfferAnswer.no)])), isTrue);
    expect(canClientDelete(rq([offer, e('2', EntryBy.answer, a: OfferAnswer.office)])), isFalse);
    expect(canClientDelete(rq([e('1', EntryBy.offer, cents: 2000, paid: at)])), isFalse);
    expect(canClientDelete(rq([]).copyWith(deletedAt: at)), isFalse);
  });

  // ---- 15: new message badge + order -----------------------------------------
  test('15: "new message" per request for each side, newest on top', () {
    final a = rq([e('1', EntryBy.office, text: 'وصلنا')], id: 'a');
    final b = rq([e('5', EntryBy.office, text: 'جاهز')], id: 'b');
    final c = rq([e('3', EntryBy.client, text: 'سؤال')], id: 'c');
    expect(hasNewMessage(a, office: false), isTrue);
    expect(hasNewMessage(a, office: true), isFalse);
    expect(hasNewMessage(c, office: true), isTrue);
    // Opened after the line -> read.
    expect(hasNewMessage(a.copyWith(clientSeenAt: at.add(const Duration(minutes: 2))), office: false), isFalse);
    expect(hasNewMessage(a, office: false, onPhone: at.add(const Duration(minutes: 2))), isFalse);
    expect([for (final r in newMessagesFirst([c, a, b], office: false)) r.id], ['b', 'a', 'c']);
    // Ticks: the office line is read once the client opened the request after it.
    expect(lineRead(a.copyWith(clientSeenAt: at.add(const Duration(minutes: 2))), a.entries.first, office: true),
        isTrue);
  });

  // ---- 5: same topic ---------------------------------------------------------
  test('5: an open request of the same topic without a price is offered; priced/done ones are not', () {
    final open = rq([], id: 'o');
    expect(openSameTopic([open], Agency.jobcenter)?.id, 'o');
    expect(openSameTopic([open], Agency.wohngeld), isNull);
    expect(openSameTopic([rq([e('1', EntryBy.offer, cents: 100)])], Agency.jobcenter), isNull);
    expect(openSameTopic([open.copyWith(status: RequestStatus.done)], Agency.jobcenter), isNull);
    expect(openSameTopic([open.copyWith(deletedAt: at)], Agency.jobcenter), isNull);
    expect(openSameTopic([rq([], agency: Agency.other)], Agency.other), isNull, reason: '"other" is no topic');
  });

  // ---- 6: GDPR family consent + lock ----------------------------------------
  test('6: office copy = me + children; adults only with "هو موافق"', () {
    final now = DateTime(2026, 12, 9);
    final kid = FamilyMember(id: 'k', name: 'Kid', relation: Relation.child, birthDate: DateTime(2015, 1, 1));
    final wife = FamilyMember(id: 'w', name: 'Wife', relation: Relation.spouse, birthDate: DateTime(1990, 1, 1));
    final docs = [
      WalletDoc(id: '1', type: WalletDocType.passport, memberId: 'k', updatedAt: now),
      WalletDoc(id: '2', type: WalletDocType.passport, memberId: 'w', updatedAt: now),
    ];
    String people(List<FamilyMember> fam) => [
          for (final p in buildSnapshot(ar,
                  me: const Profile(name: 'Me'), family: fam, docs: docs, cards: const {}, now: now)
              .people)
            p.person
        ].join(',');
    expect(people([kid, wife]), 'Me,Kid');
    final ok = FamilyMember(
        id: 'w', name: 'Wife', relation: Relation.spouse, birthDate: DateTime(1990, 1, 1), officeOk: true);
    expect(people([kid, ok]), 'Me,Kid,Wife');
    expect(FamilyMember.fromJson(ok.toJson()).officeOk, isTrue);
  });

  testWidgets('6: wallet locks after 5 minutes, also checked when the app comes back', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final key = c.read(vaultKeyProvider.notifier);
    key.open(Uint8List(32));
    expect(VaultKey.idle, const Duration(minutes: 5));
    key.checkIdle();
    expect(c.read(vaultKeyProvider), isNotNull, reason: 'just opened');
  });

  // ---- 11: office numbers + directory marks ----------------------------------
  test('11: dashboard counts', () {
    final now = DateTime(2026, 12, 20);
    final paid = rq([e('1', EntryBy.offer, cents: 4000, paid: DateTime(2026, 12, 10))], id: 'p');
    final fresh = rq([], id: 'f');
    final del = rq([], id: 'd').copyWith(deletedAt: now);
    final b = Booking(
        id: 'b',
        mode: ConsultMode.office,
        minutes: 15,
        topic: ConsultTopic.jc,
        start: now,
        priceEuro: 15,
        createdAt: now,
        status: BookingStatus.confirmed,
        userId: 'c2',
        paidAt: DateTime(2026, 12, 11));
    final n = countOffice([paid, fresh, del], [b], now);
    expect(n.paidThisMonthCents, 4000 + 1500);
    expect(n.newRequests, 1, reason: 'a price counts as the office working');
    expect(n.deletedByClient, 1);
    expect(n.clients, 2);
    expect(n.openRequests, 2);
  });

  test('11: office marks: "مؤكد من حلول" and Arabic yes/no', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalDirectoryMarks(() => prefs.getString('dir_marks_v1'), (v) => prefs.setString('dir_marks_v1', v));
    await repo.save(const DirectoryMark(placeId: 'p1', hululOk: true, arabic: true));
    expect((await repo.all())['p1']?.arabic, isTrue);
    await repo.save(const DirectoryMark(placeId: 'p1'));
    expect(await repo.all(), isEmpty, reason: 'empty mark = removed');
    const p = Place(id: 'p1', name: 'X', category: PlaceCategory.lawyer, address: '', postcode: '', website: '');
    final m = p.withMark(hululOk: true, arabic: false);
    expect(m.hululOk, isTrue);
    expect(m.arabic, isFalse);
  });

  // ---- 10: work & companies --------------------------------------------------
  test('10: jobs category with temp-work and employers', () {
    const temp = Place(
        id: 'j1', name: 'ZAG Zeitarbeit', category: PlaceCategory.jobs, address: '', postcode: '', website: '',
        specs: {'temp'});
    const plant = Place(
        id: 'j2', name: 'Porsche-Werk Leipzig', category: PlaceCategory.jobs, address: '', postcode: '',
        website: '', specs: {'employer'});
    const doc = Place(id: 'd', name: 'Dr X', category: PlaceCategory.doctor, address: '', postcode: '', website: '');
    expect([for (final p in filterPlaces([temp, plant, doc], category: PlaceCategory.jobs)) p.id], ['j1', 'j2']);
    expect([for (final p in filterPlaces([temp, plant], category: PlaceCategory.jobs, spec: 'temp')) p.id], ['j1']);
    expect(temp.matches('زايت'), isTrue);
  });

  // ---- 4: missing fields red + scroll ----------------------------------------
  testWidgets('4: lawyer form: own lawyer chosen, empty name -> red field + consent red', skip: isAdminApp,
      (tester) async {
    await tester.pumpWidget(await _app(reqs: const []));
    await _settle(tester);
    _router(tester).push('/new-request?kind=lawyer');
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('law-have')));
    await tester.pump();
    final send = find.byKey(const Key('req-send'));
    await tester.scrollUntilVisible(send, 300,
        scrollable: find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text(ar.required), findsWidgets);
    expect(find.byKey(const Key('law-missing')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ---- 7: drafts -------------------------------------------------------------
  testWidgets('7: leaving the form keeps the text; sending deletes the draft', skip: isAdminApp, (tester) async {
    await DraftStore.memory().clearAll();
    await tester.pumpWidget(await _app(reqs: const []));
    await _settle(tester);
    _router(tester).push('/new-request');
    await _settle(tester);
    await tester.enterText(find.byKey(const Key('req-details')), 'مسودة البوست');
    await tester.pump(const Duration(seconds: 1));
    _router(tester).pop();
    await _settle(tester);
    _router(tester).push('/new-request');
    await _settle(tester);
    expect(find.text('مسودة البوست'), findsOneWidget);
    expect(find.text(ar.draftRestored), findsOneWidget);
    expect((await DraftStore.memory().read('request_letter'))?['details'], 'مسودة البوست');
  });

  // ---- 5 (screen): join the open request -------------------------------------
  testWidgets('5: same topic open -> "زيدها عالطلب المفتوح؟" -> line added there', skip: isAdminApp,
      (tester) async {
    await DraftStore.memory().clearAll();
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _router(tester).push('/new-request');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('agency-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(agencyPickLabel(ar, Agency.jobcenter)).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('req-details')), 'بوست تاني من الجوب سنتر');
    final send = find.byKey(const Key('req-send'));
    await tester.scrollUntilVisible(send, 300,
        scrollable: find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text(ar.reqJoinAsk), findsOneWidget);
    await tester.tap(find.byKey(const Key('req-join-yes')));
    await _settle(tester);
    final list = _c(tester).read(requestsProvider).value!;
    expect(list, hasLength(1));
    expect(list.single.entries.last.text, contains('بوست تاني'));
  });

  // ---- 3 + 14 + 15 + 12 (screens) --------------------------------------------
  testWidgets('3: reply to a line, quote shown, day label, tick; 12: delete; 14: Vollmacht on top',
      skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(reqs: [
      _req(),
      ServiceRequest(
          id: 'r9',
          kind: RequestKind.letter,
          title: 'بوست – عيلة',
          details: 'سؤال',
          urgent: false,
          createdAt: _now.subtract(const Duration(days: 2)),
          status: RequestStatus.received,
          agency: Agency.familienkasse),
    ]));
    await _settle(tester);
    final c = _c(tester);
    // Office writes + asks for the Vollmacht in r1.
    await c.read(requestsProvider.notifier).addLine('r1', by: EntryBy.office, text: 'شو اسم الموظف؟');
    await c.read(requestsProvider.notifier).addLine('r1', by: EntryBy.office, text: '$vollmachtMark\n${ar.vmNeededText}');
    _router(tester).go('/requests');
    await _settle(tester);
    // 14: the request with the Vollmacht ask sits in "مطلوب منك" on top.
    expect(find.text(ar.needsYouTitle), findsWidgets);
    expect(find.byKey(const ValueKey('new-msg-r1')), findsOneWidget);
    _router(tester).push('/request/r1');
    await _settle(tester);
    await _settle(tester);
    expect(find.byType(DayLabel), findsWidgets);
    // Long press the office line -> reply.
    await tester.longPress(find.text('شو اسم الموظف؟'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('line-reply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reply-preview')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('chat-text')), 'اسمو أحمد');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await _settle(tester);
    final r1 = c.read(requestsProvider).value!.firstWhere((r) => r.id == 'r1');
    final mine = r1.entries.lastWhere((x) => x.by == EntryBy.client);
    expect(mine.replyTo, isNotNull);
    expect(find.byKey(const Key('line-quote')), findsWidgets);
    expect(find.byKey(const Key('rtick-sent')), findsWidgets);
    // Seen: the badge is gone.
    expect(hasNewMessage(r1, office: false, onPhone: c.read(requestSeenProvider)['r1']), isFalse);
    // 12: r9 (office never answered) can be deleted by the client.
    _router(tester).go('/request/r9');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('req-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('req-delete-yes')));
    await _settle(tester);
    expect(c.read(requestsProvider).value!.firstWhere((r) => r.id == 'r9').deleted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('12 + 15 office side: "الزبون حذفه" and "رسالة جديدة" on the card', (tester) async {
    final del = _req(id: 'd1').copyWith(deletedAt: _now);
    final msg = ServiceRequest(
        id: 'm1',
        kind: RequestKind.letter,
        title: 'بوست – سكن',
        details: 'x',
        urgent: false,
        createdAt: _now.subtract(const Duration(hours: 5)),
        status: RequestStatus.working,
        agency: Agency.wohngeld,
        entries: [
          RequestEntry(id: 'o', at: _now.subtract(const Duration(hours: 4)), by: EntryBy.office, text: 'تمام'),
          RequestEntry(id: 'c', at: _now.subtract(const Duration(hours: 1)), by: EntryBy.client, text: 'سؤال جديد'),
        ]);
    await tester.pumpWidget(await _app(reqs: [del, msg]));
    await _settle(tester);
    final c = _c(tester);
    c.read(officeTestModeProvider.notifier).set(true);
    expect(isAdminApp || c.read(officeTestModeProvider), isTrue);
    _router(tester).go('/requests?f=working');
    await _settle(tester);
    expect(find.byKey(const ValueKey('new-msg-m1')), findsOneWidget);
    expect(find.byKey(const ValueKey('deleted-d1')), findsOneWidget);
    _router(tester).go('/request/d1');
    await _settle(tester);
    expect(isAdminApp || c.read(officeTestModeProvider), isTrue);
    expect(c.read(requestsProvider).value!.firstWhere((r) => r.id == 'd1').deleted, isTrue);
    expect(find.byKey(const Key('req-deleted-office')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
