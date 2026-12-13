import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/arrange/data/appointment_request.dart';
import 'package:hulul/features/chat/ui/voice_note_field.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/requests/ui/request_widgets.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 11 (owner 2026-12-02): clear paths in both apps, every card opens
/// its own page, "مطلوب منك", voice in requests, no title, no "شي تاني".

final _now = DateTime.now();

ServiceRequest _req({List<RequestEntry> entries = const [], RequestStatus status = RequestStatus.reviewing}) =>
    ServiceRequest(
      id: 'r1',
      kind: RequestKind.letter,
      title: 'بوست – جوب سنتر',
      details: 'وصلني بوست وما فهمتو',
      urgent: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
      entries: entries,
      status: status,
      agency: Agency.jobcenter,
    );

Booking _booking() => Booking(
      id: 'b1',
      mode: ConsultMode.call,
      minutes: 10,
      topic: ConsultTopic.values.first,
      start: DateTime(_now.year, _now.month, _now.day + 1, 11),
      priceEuro: 10,
      createdAt: _now,
      status: BookingStatus.confirmed,
    );

AppointmentRequest _arranged() => AppointmentRequest(
      id: 'a1',
      category: ArrangeCategory.doctor,
      city: 'Leipzig',
      arabicWish: true,
      reason: 'وجع بالركبة',
      urgency: ArrangeUrgency.normal,
      windows: const {TimeWindow.morning},
      alternative: Alternative.earliest,
      feeEuro: 15,
      createdAt: _now,
    );

Future<Widget> _app({List<ServiceRequest>? requests}) async {
  SharedPreferences.setMockInitialValues({
    'welcome_v1': true,
    'locale': 'ar',
    'requests_v1': jsonEncode([for (final r in requests ?? [_req()]) r.toJson()]),
    'bookings_v1': jsonEncode([_booking().toJson()]),
    'arrange_v1': jsonEncode([_arranged().toJson()]),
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

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  final t = AppLocalizationsAr();

  group('rules', () {
    test('no "شي تاني" for new requests; title is made from type + office', () {
      expect(newRequestKinds, isNot(contains(RequestKind.other)));
      expect(newRequestKinds, contains(RequestKind.lawyerCase));
      final title = autoTitle(t, RequestKind.letter, Agency.jobcenter);
      expect(title, contains(t.kindLetter));
      expect(title.length, inInclusiveRange(1, 80));
    });

    test('voice file names carry their seconds', () {
      final n = voiceFileName('voice-1.m4a', 42);
      expect(isVoiceFile(n), isTrue);
      expect(voiceSecondsOf(n), 42);
      expect(isVoiceFile('voice-123.webm'), isTrue); // chat voices without seconds
      expect(isVoiceFile('bescheid.pdf'), isFalse);
      expect(isVoiceFile('voice-notes.pdf'), isFalse);
    });

    test('papers asked -> "مطلوب منك" until the client sends a file', () {
      final ask = RequestEntry(
          id: 'e1', at: _now.subtract(const Duration(hours: 1)), by: EntryBy.office, text: '$papersMark\nجواز السفر\nعقد الإيجار');
      expect(papersOf(ask), ['جواز السفر', 'عقد الإيجار']);
      expect(papersPending(_req(entries: [ask])), isTrue);
      expect(needsClient(_req(entries: [ask])), isTrue);
      // A text answer alone does not count, a file does.
      final text = RequestEntry(id: 'e2', at: _now, by: EntryBy.client, text: 'بكرا');
      expect(papersPending(_req(entries: [ask, text])), isTrue);
      final file = RequestEntry(id: 'e3', at: _now, by: EntryBy.client, files: [_file('pass.pdf')]);
      expect(papersPending(_req(entries: [ask, file])), isFalse);
      // Done = nothing pending.
      expect(papersPending(_req(entries: [ask], status: RequestStatus.done)), isFalse);
    });

    test('price offer waits for the answer', () {
      final offer = RequestEntry(id: 'o1', at: _now, by: EntryBy.offer, amountCents: 4000);
      expect(offerPending(_req(entries: [offer])), isTrue);
      final answer = RequestEntry(id: 'o2', at: _now, by: EntryBy.answer, answer: OfferAnswer.office);
      expect(offerPending(_req(entries: [offer, answer])), isFalse);
    });

    test('three filters and whose turn it is', () {
      final fresh = _req(status: RequestStatus.received);
      expect(matchesFilter(fresh, RequestFilter.received), isTrue);
      expect(matchesFilter(fresh, RequestFilter.done), isFalse);
      expect(turnOf(fresh), Turn.fresh);
      final ask = RequestEntry(id: 'e9', at: _now, by: EntryBy.office, text: '$vollmachtMark\nوكالة');
      final waiting = _req(status: RequestStatus.working, entries: [ask]);
      expect(vollmachtPending(waiting), isTrue);
      expect(turnOf(waiting), Turn.client);
      expect(matchesFilter(waiting, RequestFilter.working), isTrue);
      final done = _req(status: RequestStatus.done);
      expect(matchesFilter(done, RequestFilter.working), isFalse);
      expect(matchesFilter(done, RequestFilter.done), isTrue);
      expect(turnOf(done), Turn.done);
    });
  });

  // The owner should never have to find white screens again: every tab,
  // every page address, both as client and as office.
  for (final office in [false, true]) {
    testWidgets('every tab and page opens (office: $office)', (tester) async {
      await tester.pumpWidget(await _app());
      await _settle(tester);
      if (office) {
        _container(tester).read(officeTestModeProvider.notifier).set(true);
        await _settle(tester);
      }
      final routes = [
        '/', '/requests', '/requests?f=received', '/bookings', '/bookings?f=today', '/bookings?f=unpaid',
        '/chat', '/wallet', '/settings', '/clients', '/client/c1', '/new-request', '/new-request?start=x',
        '/request/r1', '/booking/b1', '/arranged/a1', '/case/jobcenter', '/consult', '/arrange',
        '/directory', '/office', '/inbox', '/plans', '/help',
        // Old addresses still lead somewhere real.
        '/requests/new', '/requests/r1', '/requests/case/jobcenter',
      ];
      for (final r in routes) {
        _router(tester).go(r);
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: r);
        expect(find.byKey(const Key('not-found')), findsNothing, reason: r);
      }
      // Bottom bar: 4 tabs (no general chat since 2026-12-06), each opens.
      _router(tester).go('/');
      await _settle(tester);
      final tabKeys = isAdminApp
          ? const ['tab-home', 'tab-requests', 'tab-bookings', 'tab-clients']
          : const ['tab-home', 'tab-requests', 'tab-bookings', 'tab-wallet'];
      for (final key in tabKeys) {
        final tab = find.byKey(Key(key));
        expect(tab, findsOneWidget, reason: key);
        await tester.tap(tab);
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: key);
      }
    });
  }

  // Run also as the admin app: flutter test --dart-define=APP_FLAVOR=admin test/round11_test.dart
  testWidgets('admin tabs: اليوم · الطلبات · المواعيد · الزبائن', skip: !isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(requests: [_req(status: RequestStatus.received)]));
    await _settle(tester);
    for (final (key, label) in [
      ('tab-home', t.navToday),
      ('tab-requests', t.navRequestsOffice),
      ('tab-bookings', t.navBookingsOffice),
      ('tab-clients', t.navClients),
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: label);
    }
    _container(tester).read(officeTestModeProvider.notifier).set(true);
    await _settle(tester);
    // "اليوم" shows what needs action; each line opens the thing itself.
    await tester.tap(find.descendant(
      of: find.byKey(const ValueKey('today-request-r1')),
      matching: find.byType(InkWell),
    ));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vm-ask')), findsOneWidget);
    expect(find.byKey(const Key('papers-ask')), findsOneWidget);
  });

  testWidgets('client tabs: الرئيسية · طلباتي · مواعيدي · أوراقي', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    for (final (key, label) in [
      ('tab-home', t.navHome),
      ('tab-requests', t.navRequests),
      ('tab-bookings', t.navBookings),
      ('tab-wallet', t.navWallet),
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: label);
    }
    // "حسابي" is the round icon on top of home.
    await tester.tap(find.byKey(const Key('open-settings')));
    await _settle(tester);
    expect(find.text(t.navSettings), findsWidgets);
  });

  testWidgets('a booking card opens the booking page, not the booking form', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _router(tester).go('/bookings');
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('booking-b1')));
    await _settle(tester);
    expect(find.byKey(const Key('booking-status')), findsOneWidget);
    expect(find.text(t.consultTitle), findsNothing);
    // Back: the list again.
    _router(tester).pop();
    await _settle(tester);
    expect(find.byKey(const ValueKey('booking-b1')), findsOneWidget);
  });

  testWidgets('old chat links open the bookings (round 17: no general chat)', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    for (final p in ['/chat', '/talk']) {
      _router(tester).go(p);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('booking-b1')), findsOneWidget);
    }
  });

  testWidgets('office asks for papers -> client sees "مطلوب منك" with a send button', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    final c = _container(tester);
    await c.read(requestsProvider.notifier).addLine('r1', by: EntryBy.office, text: '$papersMark\nجواز السفر');
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.text(t.needsYouTag), findsWidgets);
    _router(tester).go('/request/r1');
    await _settle(tester);
    expect(find.byKey(const Key('papers-needed')), findsOneWidget);
    expect(find.text('• جواز السفر'), findsOneWidget);
    expect(find.byKey(const Key('papers-send')), findsOneWidget);
    // Reply bar: voice button while nothing is typed.
    expect(find.byKey(const Key('chat-text')), findsOneWidget);
  });

  testWidgets('office: requests list has filters and no "new request" button', (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _container(tester).read(officeTestModeProvider.notifier).set(true);
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.byKey(const Key('req-new-fab')), findsNothing);
    expect(find.byKey(const ValueKey('rf-received')), findsOneWidget);
    expect(find.byKey(const Key('req-search')), findsOneWidget);
    // The office request page has the "ask for papers" button.
    _router(tester).go('/request/r1');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('papers-ask')), findsOneWidget);
  });

  testWidgets('new request: no title field, no "شي تاني", voice button', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _router(tester).go('/new-request');
    await _settle(tester);
    expect(find.byKey(const Key('req-title')), findsNothing);
    expect(find.byKey(const ValueKey('kind-other')), findsNothing);
    // Round 14: no kind chooser; the lawyer case has its own home button.
    expect(find.byKey(const ValueKey('kind-lawyerCase')), findsNothing);
    expect(find.byKey(const ValueKey('law-consent')), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const Key('req-voice')), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('req-voice')), findsOneWidget);
  });
}

Attachment _file(String name) => Attachment(id: name, name: name, sizeBytes: 10, createdAt: _now);
