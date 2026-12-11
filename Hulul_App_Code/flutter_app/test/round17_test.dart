import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/requests/ui/request_widgets.dart';
import 'package:hulul/features/consult/domain/booking_rules.dart';
import 'package:hulul/features/office/ui/clients_screen.dart' show ClientFileScreen;
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round 17 (owner 2026-12-07): price -> pay -> Vollmacht, lawyer prices,
/// new topics, consultation prices, no general chat. Both flavors.

final _now = DateTime.now();

ServiceRequest _req() => ServiceRequest(
      id: 'r1',
      kind: RequestKind.lawyerCase,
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
  final t = AppLocalizationsAr();
  final at = DateTime(2026, 12, 7, 10);
  RequestEntry e(String id, EntryBy by, {String text = '', int? cents, OfferAnswer? a, DateTime? paid, List<Attachment> files = const []}) =>
      RequestEntry(id: id, at: at.add(Duration(minutes: int.parse(id))), by: by, text: text, amountCents: cents, answer: a, paidAt: paid, files: files);
  ServiceRequest r(List<RequestEntry> entries, {String id = 'x', String? client = 'c1'}) => ServiceRequest(
      id: id, kind: RequestKind.letter, title: 't', details: 'd', urgent: false, createdAt: at, entries: entries, clientId: client);

  test('Vollmacht asked right after the price is paid or accepted, only once for all services', () {
    final offer = e('1', EntryBy.offer, cents: 5000);
    expect(vollmachtPending(r([offer])), isFalse); // not accepted yet
    final paid = r([e('1', EntryBy.offer, cents: 5000, paid: at.add(const Duration(hours: 1)))]);
    expect(vollmachtPending(paid), isTrue);
    expect(needsClient(paid), isTrue);
    final atOffice = r([offer, e('2', EntryBy.answer, a: OfferAnswer.office)]);
    expect(vollmachtPending(atOffice), isTrue);
    final saidNo = r([offer, e('2', EntryBy.answer, a: OfferAnswer.no)]);
    expect(vollmachtPending(saidNo), isFalse);
    // Signed PDF in this request -> done.
    final pdf = Attachment(id: 'f', name: 'Vollmacht_2026-12-07.pdf', sizeBytes: 1, createdAt: at);
    expect(vollmachtPending(r([...atOffice.entries, e('3', EntryBy.client, files: [pdf])])), isFalse);
    // "sent" button line carries the mark.
    expect(vollmachtPending(r([...atOffice.entries, e('3', EntryBy.client, text: '$vollmachtMark ${t.vmDoneLine}')])), isFalse);
    // Signed earlier in another request of the same client -> not asked again.
    final other = r([e('4', EntryBy.client, files: [pdf])], id: 'y');
    expect(vollmachtOnFile([atOffice, other], atOffice), isTrue);
    expect(vollmachtPending(atOffice, onFile: true), isFalse);
    // Another client's Vollmacht does not count.
    final stranger = r([e('4', EntryBy.client, files: [pdf])], id: 'z', client: 'c2');
    expect(vollmachtOnFile([atOffice, stranger], atOffice), isFalse);
  });

  test('consultation: 15 min 15 EUR, 30 min 25 EUR', () {
    expect(consultDurations, [15, 30]);
    expect(priceFor(15), 15);
    expect(priceFor(30), 25);
  });

  test('post/transaction topics include the consultation topics', () {
    for (final a in [Agency.einbuergerung, Agency.niederlassung, Agency.heirat, Agency.miete, Agency.schulden]) {
      expect(Agency.values, contains(a));
    }
    expect(agencyLabel(t, Agency.einbuergerung), t.topic_einb);
    expect(agencyLabel(t, Agency.niederlassung), t.topic_nieder);
    expect(oldAgencyNames.contains(Agency.einbuergerung.name), isFalse);
  });

  test('office client file has no chat tab', () {
    expect(ClientFileScreen.tabs, isNot(contains('chat')));
  });

  testWidgets('lawyer case: office types its own price -> client accepts -> Vollmacht card', (tester) async {
    await tester.pumpWidget(await _app());
    await _settle(tester);
    final office = _c(tester).read(officeTestModeProvider.notifier);
    office.set(true);
    _router(tester).go('/request/r1');
    await _settle(tester);
    await tester.tap(find.byKey(const Key('act-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('offer-new')));
    await tester.pumpAndSettle();
    // Owner 2026-12-07: no ready prices, empty fields.
    expect(find.byKey(const Key('offer-law-50')), findsNothing);
    await tester.enterText(find.byKey(const Key('offer-amount')), '200');
    await tester.enterText(find.byKey(const Key('offer-what')), 'متابعة القضية');
    await tester.pump();
    await tester.tap(find.byKey(const Key('offer-send')));
    await _settle(tester);
    final req = _c(tester).read(requestsProvider).value!.single;
    final o = req.entries.lastWhere((x) => x.by == EntryBy.offer);
    expect(o.amountCents, 20000);
    expect(o.text, 'متابعة القضية');
    expect(tester.takeException(), isNull);
    if (isAdminApp) return;
    office.set(false);
    await _settle(tester);
    expect(find.byKey(const Key('offer-vm-note')), findsOneWidget);
    await _c(tester).read(requestsProvider.notifier).addLine('r1', by: EntryBy.answer, answer: OfferAnswer.office);
    await _settle(tester);
    expect(find.byKey(const Key('vm-needed')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
