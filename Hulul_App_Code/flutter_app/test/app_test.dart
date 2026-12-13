import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<Place> _places;

Future<Widget> _app({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues({'welcome_v1': true, ...prefs});
  final p = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      // Asset IO does not finish inside the fake clock of widget tests.
      placesProvider.overrideWith((ref) async => _places),
    ],
    child: const HululApp(),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _places = await DirectoryRepository(rootBundle).all();
  });

  group('Place', () {
    test('parses a row and skips bad rows', () {
      final p = Place.fromJson({
        'id': 'x', 'name': 'Praxis Dr. Test', 'cat': 'doctor',
        'addr': 'Eisenbahnstraße 1, 04315 Leipzig', 'plz': '04315', 'web': '',
      })!;
      expect(p.category, PlaceCategory.doctor);
      expect(p.matches('eisenbahn'), isTrue);
      expect(p.matches('0431'), isTrue);
      expect(p.matches('dresden'), isFalse);
      expect(p.mapsUri.host, 'www.google.com');
      expect(Place.fromJson({'id': 'y', 'name': 'A', 'cat': 'unknown'}), isNull);
      expect(Place.fromJson({'id': 'z', 'name': ' ', 'cat': 'tax'}), isNull);
    });

    test('bundled Leipzig file loads all valid rows', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final places = await DirectoryRepository(rootBundle).all();
      expect(places.length, greaterThan(700));
    });
  });

  testWidgets('starts in Arabic (RTL) and switches to German (LTR)', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'ar'}));
    await tester.pumpAndSettle();
    expect(find.textContaining('شو بتحتاج اليوم؟', findRichText: true), findsOneWidget);
    expect(Directionality.of(tester.element(find.byKey(const Key('home-greeting')))), TextDirection.rtl);

    await tester.tap(find.byKey(const Key('language-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    expect(find.text('Termine'), findsWidgets); // round 11: bottom bar
    expect(Directionality.of(tester.element(find.textContaining('Hallo,', findRichText: true))), TextDirection.ltr);
  });

  testWidgets('language choice is saved', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'en'}));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hello,', findRichText: true), findsOneWidget);
  });

  testWidgets('translation document request exposes pages and consent only for documents',
      skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'ar'}));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    router.go('/interpret', extra: '');
    await tester.pumpAndSettle();

    final appointmentChoice = find.byKey(const Key('int-appointment'));
    await tester.ensureVisible(appointmentChoice);
    await tester.tap(appointmentChoice);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('int-place')), findsOneWidget);
    expect(find.byKey(const Key('int-when')), findsOneWidget);
    expect(find.byKey(const Key('int-share')), findsNothing);

    final documentChoice = find.byKey(const Key('int-document'));
    await tester.scrollUntilVisible(documentChoice, 200);
    await tester.tap(documentChoice);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('int-pages')), findsOneWidget);
    expect(find.byKey(const Key('int-share')), findsOneWidget);
    expect(find.byKey(const Key('int-certified')), findsOneWidget);
    expect(find.byKey(const Key('int-when')), findsNothing);
  });

  // UI/UX phase 3 (2026-11-26): the home has one way into the directory, the
  // search box; the category is picked inside the directory.
  testWidgets('home search opens the directory, category filter and search work', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'de'}));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-search')));
    await tester.pumpAndSettle();
    expect(find.text('Verzeichnis Leipzig'), findsOneWidget);
    // The category pills are a lazy horizontal list.
    // (The list rows also say "Steuerberatung" since the bigger directory.)
    final bar = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal);
    final pills = find.descendant(of: bar, matching: find.byType(Scrollable));
    final taxPill = find.descendant(of: bar, matching: find.text('Steuerberatung'));
    await tester.scrollUntilVisible(taxPill, 150, scrollable: pills.first);
    await tester.pumpAndSettle();
    await tester.tap(taxPill);
    await tester.pumpAndSettle();
    expect(find.text('210 Treffer'), findsOneWidget); // after the clean-up 2026-12-07 (was 220)

    await tester.enterText(find.byKey(const Key('directory-search')), 'zzzz-nothing');
    await tester.pumpAndSettle();
    expect(find.text('Nichts gefunden. Versuch einen anderen Begriff.'), findsOneWidget);
  });

  testWidgets('send a letter request from home and see it in the list', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'ar'}));
    await tester.pumpAndSettle();
    // Model B home: the letter card is the first big card.
    await tester.tap(find.byKey(const Key('home-letter')));
    await tester.pumpAndSettle();

    final send = find.byKey(const Key('req-send'));
    final form = find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(send, 300, scrollable: form);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    // Round 11: no title any more; the story (text or voice) is needed.
    expect(find.byKey(const Key('req-title')), findsNothing);
    expect(find.byKey(const Key('story-missing')), findsOneWidget);

    // Owner 2026-12-01: the type must be chosen.
    expect(find.byKey(const Key('agency-missing')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('agency-pick')), -300, scrollable: form);
    await tester.tap(find.byKey(const Key('agency-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الجوب سنتر (Jobcenter)').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('req-details')), 300, scrollable: form);
    await tester.enterText(find.byKey(const Key('req-details')), 'بدهن أوراق جديدة');
    await tester.scrollUntilVisible(send, 300, scrollable: form);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    // Owner 2026-12-07: no Vollmacht sheet right after sending (only after
    // the client accepted the price).
    expect(find.byKey(const Key('vm-ask-yes')), findsNothing);

    // Round 11: straight into the request's own page, title made for him.
    expect(find.text('ملف الطلب'), findsOneWidget);
    expect(find.textContaining('بدهن أوراق جديدة'), findsOneWidget);
    expect(find.textContaining('جوب سنتر'), findsWidgets);
  });

  testWidgets('arrange: blocked until the basic data is filled in', (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'ar'}));
    await tester.pumpAndSettle();
    // Round 13: the tile is hidden; the page still works.
    expect(find.text('احجزلي موعد'), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/arrange');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('arr-fill-profile')), findsOneWidget);
    final send = find.byKey(const Key('arr-send'));
    final form = find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(send, 300, scrollable: form);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('عبّي معلوماتي'), findsWidgets); // snackbar action + box button
    expect(find.text('مواعيد طلبت نحجزها'), findsNothing);
  });

  testWidgets('arrange an appointment from the gold tile and see it in my requests',
      (tester) async {
    await tester.pumpWidget(await _app(prefs: {
      'locale': 'ar',
      'profile_v1': jsonEncode({
        'name': 'Ahmad Al Ali',
        'birthDate': '1990-05-01T00:00:00.000',
        'phone': '+49 151 2345678',
        'insurer': 'AOK',
      }),
    }));
    await tester.pumpAndSettle();
    // Round 13: the tile is hidden; the page still works.
    expect(find.text('احجزلي موعد'), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/arrange');
    await tester.pumpAndSettle();
    expect(find.text('عند مين؟'), findsOneWidget);
    expect(find.text('Ahmad Al Ali'), findsOneWidget);

    final send = find.byKey(const Key('arr-send'));
    final form = find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(send, 300, scrollable: form);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('احجزلي موعد'), findsWidgets); // still on the form

    await tester.scrollUntilVisible(find.byKey(const Key('ref-later')), -300, scrollable: form);
    await tester.tap(find.byKey(const Key('ref-later')));
    await tester.scrollUntilVisible(find.byKey(const Key('arr-why')), 200, scrollable: form);
    await tester.enterText(find.byKey(const Key('arr-why')), 'وجع بالركبة من شهرين');
    await tester.scrollUntilVisible(find.byKey(const Key('urg-urgent')), 200, scrollable: form);
    await tester.tap(find.byKey(const Key('urg-urgent')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('arr-ok2')), 300, scrollable: form);
    expect(find.byKey(const Key('arr-fee')), findsOneWidget);
    // The bottom bar can cover them in the 800x600 test window.
    for (final k in ['arr-ok1', 'arr-ok2']) {
      tester
          .widget<CheckboxListTile>(
              find.descendant(of: find.byKey(Key(k)), matching: find.byType(CheckboxListTile)))
          .onChanged!(true);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(send, 300, scrollable: form);
    tester.widget<FilledButton>(send).onPressed!();
    await tester.pumpAndSettle();

    // Round 11: straight to the request's own page (not the form again).
    expect(find.textContaining('وجع بالركبة من شهرين'), findsOneWidget);
    expect(find.byKey(const Key('arr-send')), findsNothing);
  });

  testWidgets('back on home asks before leaving (owner 2026-11-23)', skip: isAdminApp, (tester) async {
    await tester.pumpWidget(await _app(prefs: {'locale': 'ar'}));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('متأكد بدك تطلع من التطبيق؟'), findsOneWidget);
    await tester.tap(find.text('لا، خليني'));
    await tester.pumpAndSettle();
    expect(find.textContaining('شو بتحتاج اليوم؟', findRichText: true), findsOneWidget);
  });
}
