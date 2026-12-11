import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 16: both sides of the same flow (owner: fixes must match in the
/// client AND the admin app). Runs in both flavors.

final _now = DateTime.now();

ServiceRequest _req() => ServiceRequest(
      id: 'r1',
      kind: RequestKind.letter,
      title: 'بوست – جوب سنتر',
      details: 'وصلني بوست',
      urgent: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
      entries: const [],
      status: RequestStatus.reviewing,
      agency: Agency.jobcenter,
    );

Future<Widget> _app() async {
  SharedPreferences.setMockInitialValues({
    'welcome_v1': true,
    'locale': 'ar',
    'requests_v1': jsonEncode([_req().toJson()]),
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
  testWidgets('office declines a request with a reason -> request closed, client reads it', (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    final office = _c(tester).read(officeTestModeProvider.notifier);
    office.set(true);
    _router(tester).go('/request/r1');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reject-act')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reject-r1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('reject-send')));
    await _settle(tester);
    final r = _c(tester).read(requestsProvider).value!.single;
    expect(r.status, RequestStatus.done);
    expect(r.entries.any((e) => e.text.startsWith('[Abgelehnt]')), isTrue);
    // The mark itself is never shown.
    expect(find.textContaining('[Abgelehnt]'), findsNothing);
    if (isAdminApp) return;
    office.set(false);
    await _settle(tester);
    expect(find.textContaining('[Abgelehnt]'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('client: no general conversation (round 17), lawyer form has no office picker', skip: isAdminApp,
      (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    _router(tester).go('/requests');
    await _settle(tester);
    expect(find.byKey(const Key('pinned-chat')), findsNothing);
    _router(tester).go('/new-request?kind=lawyer');
    await _settle(tester);
    expect(find.byKey(const Key('agency-pick')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
