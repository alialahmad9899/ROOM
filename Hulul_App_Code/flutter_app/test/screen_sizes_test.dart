// Every screen on small, normal, big phones, a tablet and in landscape,
// in Arabic and German, plus big system font on small phones.
// Any layout overflow or exception = a failure with route + size.
// (Full check 2026-11-26: no emulator, real layout in the test engine.)
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/legal/legal_texts.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<Place> _places;

const _routes = [
  '/', '/consult', '/arrange', '/directory', '/requests', '/requests/new', '/new-request',
  '/requests/x1', '/requests/case/hulul', '/case/jobcenter', '/bookings', '/bookings?f=today',
  '/booking/b1', '/arranged/a1', '/requests?f=received', '/chat', '/wallet', '/wallet?tab=numbers',
  '/settings', '/profile', '/plans', '/consents', '/help', '/provider',
  '/office', '/clients', '/client/c1', '/inbox', '/interpret', '/place', '/translators', '/partner',
  '/t/abc123', '/request/x1', '/letters', '/vollmacht', '/login', '/signup',
  '/welcome', '/legal/', '/no-such-page',
];

const _combos = <(double, double, String, double)>[
  (320, 568, 'ar', 1), (320, 568, 'de', 1),
  (360, 640, 'ar', 1), (360, 640, 'de', 1),
  (393, 852, 'ar', 1), (393, 852, 'de', 1),
  (430, 932, 'ar', 1), (430, 932, 'de', 1),
  (800, 1280, 'ar', 1), (800, 1280, 'de', 1),
  (640, 360, 'ar', 1), (640, 360, 'de', 1),
  (932, 430, 'ar', 1), (932, 430, 'de', 1),
  (360, 640, 'ar', 1.5), (360, 640, 'de', 1.5),
  (320, 568, 'ar', 1.3), (320, 568, 'de', 1.3),
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Real fonts: the default test font draws every letter as a wide box
    // and reports overflows that never happen on a phone.
    for (final (family, files) in [
      ('PlexArabic', ['Regular', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/IBMPlexSansArabic-$w.ttf')),
      // Round 11: the app uses the phone's font (Roboto + Noto Arabic on
      // Android); Plex stands in for it here, about the same width.
      ('Roboto', ['Regular', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/IBMPlexSansArabic-$w.ttf')),
      ('PhRegular', ['assets/fonts/Phosphor.ttf']),
      ('PhFill', ['assets/fonts/Phosphor-Fill.ttf']),
      ('PhDuotone', ['assets/fonts/Phosphor-Duotone.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(rootBundle.load(f));
      }
      await loader.load();
    }
    _places = await DirectoryRepository(rootBundle).all();
  });

  final legal = LegalDoc.values.map((d) => '/legal/${d.name}').toList();
  final routes = [..._routes.where((r) => r != '/legal/'), ...legal];

  for (final (w, h, lang, scale) in _combos) {
    testWidgets('all screens ${w.toInt()}x${h.toInt()} $lang font $scale', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({'welcome_v1': true, 'locale': lang});
      final p = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          placesProvider.overrideWith((ref) async => _places),
        ],
        child: const HululApp(),
      ));
      await tester.pump(const Duration(milliseconds: 400));

      final problems = <String>[];
      var at = '/';
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final first = d.exceptionAsString().split('\n').first;
        if (first.contains('MissingPluginException')) return; // no phone plugins here
        final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(d.toString())?.group(0) ?? '';
        problems.add('$at: $first $where');
      };
      try {
        for (final r in routes) {
          at = r;
          final router = GoRouter.of(tester.element(find.byType(Navigator).first));
          final extra = r == '/place' ? _places.first : (r == '/interpret' ? '' : null);
          router.go(r, extra: extra);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          final e = tester.takeException();
          if (e != null) problems.add('$r: ${e.toString().split('\n').first}');
        }
      } finally {
        FlutterError.onError = old;
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(problems.toSet().toList(), isEmpty);
    });
  }
}
