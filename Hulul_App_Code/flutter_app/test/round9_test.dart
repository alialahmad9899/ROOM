import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/app.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> _app({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues({'welcome_v1': true, 'locale': 'ar', ...prefs});
  final p = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      placesProvider.overrideWith((ref) async => const []),
    ],
    child: const HululApp(),
  );
}

String _oneRequest() => jsonEncode([
      ServiceRequest(
        id: 'r1',
        kind: RequestKind.letter,
        title: 'بوست من الجوب سنتر',
        details: 'وصلني بوست وما فهمتو',
        urgent: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ).toJson()
    ]);

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

void main() {
  // Owner round 9 point 8: office board -> tap a request -> white screen.
  testWidgets('office requests list opens a request without errors', (tester) async {
    await tester.pumpWidget(await _app(prefs: {'requests_v1': _oneRequest()}));
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(officeTestModeProvider.notifier)
        .set(true);
    _router(tester).go('/requests');
    await tester.pumpAndSettle();
    await tester.tap(find.text('بوست من الجوب سنتر').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('وصلني بوست وما فهمتو'), findsWidgets);
  });

  // Owner round 9 point 11: the requests tab must open with nothing in it.
  testWidgets('requests tab opens when empty', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();
    _router(tester).go('/requests');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  // Audit 2026-11-25: the "جرّب صوتك" button on a call booking must open
  // the sound test.
  testWidgets('call booking card opens the sound test', skip: isAdminApp, (tester) async {
    final start = DateTime.now().add(const Duration(days: 1));
    final booking = jsonEncode([
      Booking(
        id: 'b1',
        mode: ConsultMode.call,
        minutes: 10,
        topic: ConsultTopic.values.first,
        start: DateTime(start.year, start.month, start.day, 19),
        priceEuro: 10,
        createdAt: DateTime.now(),
      ).toJson()
    ]);
    await tester.pumpWidget(await _app(prefs: {'bookings_v1': booking}));
    await tester.pumpAndSettle();
    // Round 11: مواعيدي tab -> the booking's own page -> sound test.
    _router(tester).go('/bookings');
    await tester.pumpAndSettle();
    expect(find.text('مؤكَّد'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('booking-b1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('booking-status')), findsOneWidget);
    await tester.tap(find.byKey(const Key('booking-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('booking-test')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('جرّب المايك والنت قبل المكالمة'), findsOneWidget);
  });
}
