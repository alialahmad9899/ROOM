import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/core/drafts.dart';
import 'package:hulul/core/form_draft.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/notifications/inbox.dart';
import 'package:hulul/features/requests/data/requests_repository.dart' show officeTestModeProvider;
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/requests/ui/vollmacht_card.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/subscription/ui/plans_screen.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 19 (owner notes 2026-12-09 "تعديلات حلول"). Runs in both flavors:
/// `flutter test` and `flutter test --dart-define=APP_FLAVOR=admin`.

final _now = DateTime.now();
final ar = AppLocalizationsAr();

RequestEntry _e(String id, EntryBy by, {String text = 'x', int min = 0}) =>
    RequestEntry(id: id, at: _now.subtract(Duration(minutes: 60 - min)), by: by, text: text);

ServiceRequest _req({
  String id = 'r1',
  Agency agency = Agency.jobcenter,
  List<RequestEntry> entries = const [],
  RequestStatus status = RequestStatus.reviewing,
}) =>
    ServiceRequest(
      id: id,
      kind: RequestKind.letter,
      title: 'بوست',
      details: 'وصلني بوست',
      urgent: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
      entries: entries,
      status: status,
      agency: agency,
    );

Future<Widget> _app(List<ServiceRequest> reqs) async {
  SharedPreferences.setMockInitialValues({
    'welcome_v1': true,
    'locale': 'ar',
    'requests_v1': jsonEncode([for (final r in reqs) r.toJson()]),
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
  // ---- notifications: not every message -------------------------------------
  test('bell: price, papers, Vollmacht, declined, status yes; a plain message no', () {
    expect(inboxWorthy(_e('1', EntryBy.office, text: 'أهلين، شفنا البوست')), isFalse);
    expect(inboxWorthy(_e('2', EntryBy.offer)), isTrue);
    expect(inboxWorthy(_e('3', EntryBy.office, text: '$papersMark\nالعقد')), isTrue);
    expect(inboxWorthy(_e('4', EntryBy.office, text: '$vollmachtMark\nبدنا وكالة')), isTrue);
    expect(inboxWorthy(_e('5', EntryBy.office, text: '$rejectMark\nما منقدر')), isTrue);
    expect(inboxWorthy(RequestEntry(id: '6', at: _fixed, by: EntryBy.status, status: RequestStatus.done)),
        isTrue);
    expect(inboxWorthy(_e('7', EntryBy.client)), isFalse);

    final items = inboxItems([
      _req(entries: [
        _e('1', EntryBy.office, text: 'أهلين', min: 1),
        _e('2', EntryBy.office, text: '$vollmachtMark\nوكالة', min: 2),
      ])
    ], null);
    expect(items, hasLength(1));
    expect(items.single.kind, InboxKind.vollmacht);
  });

  // ---- office badge: opened = gone -------------------------------------------
  test('office: a new request counts until the office opens it once', () {
    final r = _req(status: RequestStatus.received);
    expect(officeUnopened(r), isTrue);
    expect(officeUnopened(r, onPhone: _now), isFalse);
    expect(officeUnopened(r.copyWith(officeSeenAt: _now)), isFalse);
    expect(officeUnopened(_req(status: RequestStatus.working)), isFalse);
  });

  test('strip: the newest line from the other side', () {
    final r = _req(entries: [
      _e('1', EntryBy.office, text: 'أول', min: 1),
      _e('2', EntryBy.client, text: 'رد', min: 2),
      _e('3', EntryBy.office, text: 'آخر', min: 3),
    ]);
    expect(lastLineFromOther(r, office: false)!.text, 'آخر');
    expect(lastLineFromOther(r, office: true)!.text, 'رد');
  });

  // ---- drafts for every form ---------------------------------------------------
  testWidgets('drafts: typed text comes back after leaving, gone after sending', (tester) async {
    final store = DraftStore.memory();
    await store.clearAll();
    final a = TextEditingController(), b = TextEditingController(text: 'Leipzig');
    var d = FormDraft(store: store, name: 'vollmacht', fields: {'name': a, 'city': b});
    await d.start();
    a.text = 'Malek Test';
    await d.save();
    d.dispose();

    final a2 = TextEditingController(), b2 = TextEditingController(text: 'Leipzig');
    var restored = false;
    d = FormDraft(store: store, name: 'vollmacht', fields: {'name': a2, 'city': b2});
    await d.start(onRestored: () => restored = true);
    expect(a2.text, 'Malek Test');
    expect(restored, isTrue);
    await d.done();
    expect(await store.read('vollmacht'), isNull);

    // Nothing typed = nothing kept.
    final a3 = TextEditingController();
    d = FormDraft(store: store, name: 'empty', fields: {'x': a3});
    await d.start();
    await d.save();
    expect(await store.read('empty'), isNull);
  });

  // ---- "رسالة جديدة" strip on top, both apps ------------------------------------
  testWidgets('client: strip names the request with the new message, tap opens it', (tester) async {
    if (isAdminApp) return; // the client list
    await tester.pumpWidget(await _app([
      _req(id: 'job', entries: [_e('1', EntryBy.office, text: 'جيب العقد معك', min: 5)]),
      _req(id: 'kg', agency: Agency.familienkasse),
      _req(id: 'aus', agency: Agency.auslaenderbehoerde),
    ]));
    await _settle(tester);
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.byKey(const Key('new-msg-strip')), findsOneWidget);
    expect(find.byKey(const Key('new-msg-line-job')), findsOneWidget);
    expect(find.byKey(const Key('new-msg-line-kg')), findsNothing);
    expect(find.textContaining('جيب العقد معك'), findsWidgets);
    await tester.tap(find.byKey(const Key('new-msg-line-job')));
    await _settle(tester);
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.byKey(const Key('new-msg-strip')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('office: strip shows the client message in any tab', (tester) async {
    await tester.pumpWidget(await _app([
      _req(id: 'w', status: RequestStatus.working, entries: [_e('1', EntryBy.client, text: 'بعتت الورقة')]),
    ]));
    await _settle(tester);
    _c(tester).read(officeTestModeProvider.notifier).set(true);
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.byKey(const Key('new-msg-line-w')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ---- Vollmacht ask at the END of the talk ------------------------------------
  testWidgets('client: the Vollmacht card sits after the office line', (tester) async {
    if (isAdminApp) return;
    await tester.pumpWidget(await _app([
      _req(entries: [
        _e('1', EntryBy.office, text: 'أهلين', min: 1),
        _e('2', EntryBy.office, text: '$vollmachtMark\n${ar.vmNeededText}', min: 2),
      ]),
    ]));
    await _settle(tester);
    _router(tester).go('/request/r1');
    await _settle(tester);
    expect(find.byType(VollmachtNeededCard), findsOneWidget);
    // Reverse list: the card is the lowest thing on the screen.
    final card = tester.getTopLeft(find.byType(VollmachtNeededCard)).dy;
    final line = tester.getTopLeft(find.textContaining('أهلين').first).dy;
    expect(card, greaterThan(line));
    expect(tester.takeException(), isNull);
  });

  // ---- subscription card ---------------------------------------------------------
  testWidgets('home: the new subscription card opens the plans', (tester) async {
    if (isAdminApp) return;
    await tester.pumpWidget(await _app(const []));
    await _settle(tester);
    final plan = find.byKey(const Key('home-plan'));
    await tester.scrollUntilVisible(plan, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text(ar.homePlanTitle), findsOneWidget);
    expect(find.text(ar.homePlanGo), findsOneWidget);
    await tester.ensureVisible(plan);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ar.homePlanGo));
    await _settle(tester);
    expect(find.byType(PlansScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ---- work directory ------------------------------------------------------------
  test('jobs: no state offices, agencies called "شركات وسيطة", new groups', () {
    final doc = jsonDecode(File('assets/data/leipzig.json').readAsStringSync()) as Map<String, dynamic>;
    final jobs = [for (final r in doc['rows'] as List) if (r['cat'] == 'jobs') r];
    expect(jobs.length, greaterThan(250));
    expect(jobs.where((r) => RegExp('familienkasse|agentur für arbeit|jobcenter', caseSensitive: false)
        .hasMatch(r['name'] as String)), isEmpty);
    expect(ar.specTemp, contains('شركات وسيطة'));
    expect(jobsSpecs.keys, containsAll(['temp', 'employer', 'security', 'care', 'construction']));
  });
}

final _fixed = DateTime(2026, 12, 9, 12);
