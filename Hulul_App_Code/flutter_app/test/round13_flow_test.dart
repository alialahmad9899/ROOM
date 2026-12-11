import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/arrange/data/appointment_request.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 13: the whole path from both sides.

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

  testWidgets('booking page: a message belongs to the appointment and shows tagged in the chat',
      skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _router(tester).go('/booking/b1');
    await _settle(tester);
    expect(find.byKey(const Key('booking-countdown')), findsOneWidget);
    expect(find.text(t.apptTitle), findsOneWidget);
    await tester.enterText(find.byKey(const Key('chat-text')), 'عندي سؤال عن البوست');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await _settle(tester);
    expect(find.text('عندي سؤال عن البوست'), findsOneWidget);
    expect(find.textContaining('[Termin'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('office asks for the Vollmacht -> client sees it -> sent -> gone', (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    final office = _container(tester).read(officeTestModeProvider.notifier);
    office.set(true);
    _router(tester).go('/request/r1');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vm-ask')));
    await _settle(tester);
    expect(vollmachtPending(_container(tester).read(requestsProvider).value!.single), isTrue);
    if (isAdminApp) return;
    office.set(false);
    await _settle(tester);
    expect(find.byKey(const Key('vm-needed')), findsOneWidget);
    expect(find.textContaining('[Vollmacht]'), findsNothing);
    await tester.tap(find.byKey(const Key('vm-sent')));
    await _settle(tester);
    expect(find.byKey(const Key('vm-needed')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('client home: hidden services gone, round 14: lawyer button, no Vollmacht', skip: isAdminApp,
      (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    for (final k in ['home-arrange', 'home-interpret', 'home-letters', 'home-admin']) {
      expect(find.byKey(Key(k)), findsNothing, reason: k);
    }
    expect(find.byKey(const Key('home-vollmacht')), findsNothing);
    expect(find.byKey(const Key('home-lawyer')), findsOneWidget);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
  });
}
