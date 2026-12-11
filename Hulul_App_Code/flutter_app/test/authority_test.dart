import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/authority/domain/authority_services.dart';
import 'package:hulul/features/authority/ui/authority_screen.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/data/wallet_repository.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "مساعد الدوائر" light (round 15 B): guidance lists, have / missing /
/// expired from the wallet, send only with consent into a new request.
WalletDoc doc(String id, WalletDocType type, {DateTime? expiry, String memberId = ''}) =>
    WalletDoc(id: id, type: type, memberId: memberId, expiry: expiry, updatedAt: DateTime(2026));

void main() {
  final now = DateTime(2026, 12, 6);

  test('4 groups, every service has DE + AR, office and papers; ids unique', () {
    expect({for (final s in authorityServices) s.group}, AuthorityGroup.values.toSet());
    expect({for (final s in authorityServices) s.id}.length, authorityServices.length);
    for (final s in authorityServices) {
      expect([s.ar, s.de, s.en, s.aboutAr, s.aboutDe, s.aboutEn, s.officeAr, s.officeDe, s.officeEn]
              .every((x) => x.isNotEmpty), isTrue,
          reason: s.id);
      expect(s.papers, isNotEmpty, reason: s.id);
      // Owner 2026-12-06: one language per screen. Arabic texts hold no
      // Latin letters, German/English texts no Arabic letters.
      final latin = RegExp('[A-Za-zÄÖÜäöüß]');
      final arabic = RegExp('[؀-ۿ]');
      for (final x in [s.ar, s.aboutAr, s.officeAr, for (final p in s.papers) p.ar]) {
        expect(latin.hasMatch(x), isFalse, reason: '${s.id}: $x');
      }
      for (final x in [s.de, s.en, s.aboutDe, s.aboutEn, s.officeDe, s.officeEn,
        for (final p in s.papers) ...[p.de, p.en]]) {
        expect(arabic.hasMatch(x), isFalse, reason: '${s.id}: $x');
      }
    }
  });

  test('Jobcenter help: shown as "مساعدات الجوب سنتر", Bürgergeld only a search word', () {
    final s = authorityById('grundsicherung')!;
    expect(s.ar, 'مساعدات الجوب سنتر');
    expect(s.de, 'Grundsicherung (Jobcenter)');
    expect('${s.ar}${s.de}${s.aboutAr}${s.aboutDe}'.contains('Bürgergeld'), isFalse);
    expect(searchAuthority('Bürgergeld').map((x) => x.id), contains('grundsicherung'));
    expect(searchAuthority('buergergeld').map((x) => x.id), contains('grundsicherung'));
    expect(searchAuthority('كيندرغلد').map((x) => x.id), containsAll(['kindergeld']));
    expect(searchAuthority('اقامة').map((x) => x.id), contains('verlaengerung'));
    expect(searchAuthority('zzzz'), isEmpty);
    expect(searchAuthority('  '), authorityServices);
  });

  test('have / missing / expired (= not valid) / check', () {
    const pass = GuidePaper('جواز', 'Reisepass', 'Passport', type: WalletDocType.passport);
    const bank = GuidePaper('كشف', 'Kontoauszüge', 'Bank statements');
    expect(matchPaper(pass, const [], now).state, PaperState.missing);
    expect(matchPaper(bank, [doc('a', WalletDocType.passport)], now).state, PaperState.check);
    expect(matchPaper(pass, [doc('a', WalletDocType.passport, expiry: DateTime(2026, 12, 5))], now).state,
        PaperState.expired);
    // Last day still valid.
    expect(matchPaper(pass, [doc('a', WalletDocType.passport, expiry: DateTime(2026, 12, 6))], now).state,
        PaperState.have);
    // An old expired one + a new valid one: the valid one counts.
    final m = matchPaper(pass, [
      doc('old', WalletDocType.passport, expiry: DateTime(2020)),
      doc('new', WalletDocType.passport, expiry: DateTime(2031)),
    ], now);
    expect((m.state, m.doc!.id), (PaperState.have, 'new'));
  });

  test('my papers only for me; family papers (children) from any member', () {
    const pass = GuidePaper('جواز', 'Reisepass', 'Passport', type: WalletDocType.passport);
    const kids = GuidePaper('ميلاد', 'Geburtsurkunden', 'Birth certificates',
        type: WalletDocType.birth, scope: PaperScope.family);
    final wifePass = doc('w', WalletDocType.passport, memberId: 'm1', expiry: DateTime(2030));
    final childBirth = doc('c', WalletDocType.birth, memberId: 'm2');
    expect(matchPaper(pass, [wifePass], now).state, PaperState.missing);
    expect(matchPaper(kids, [childBirth], now).state, PaperState.have);
  });

  test('sendable = valid papers only, each once; summary lists only chosen ones', () {
    final s = authorityById('verlaengerung')!;
    final docs = [
      doc('p', WalletDocType.passport, expiry: DateTime(2030)),
      doc('r', WalletDocType.residence, expiry: DateTime(2026, 1, 1)),
      doc('a', WalletDocType.anmeldung),
    ];
    final m = matchService(s, docs, now);
    expect(sendableDocs(m).map((d) => d.id), ['p', 'a']);
    final text = authoritySummary(s, m,
        lang: 'ar',
        numberLabel: 'رقم:',
        untilLabel: 'صالح لـ',
        chosen: {'p'},
        head: 'H',
        haveTitle: 'HAVE',
        missingTitle: 'MISS',
        expiredTitle: 'EXP',
        checkTitle: 'CHECK',
        note: 'NOTE');
    final lines = text.split('\n');
    expect(lines.first, 'H: ${s.ar}');
    final have = lines.indexOf('HAVE');
    expect(lines[have + 1], '• جواز السفر – صالح لـ 01.01.2030');
    expect(text.contains('ورقة تسجيل السكن'), isFalse, reason: 'not chosen = not named');
    expect(RegExp('[A-Za-z]').hasMatch(text.replaceAll(RegExp('[HAVEMISXPCKNOT]'), '')), isFalse,
        reason: 'Arabic request text has no German');
    expect(lines[lines.indexOf('EXP') + 1], '• الإقامة');
    expect(text.contains('MISS'), isTrue); // rent contract, health card
    expect(lines.last, 'NOTE');
  });

  testWidgets('service page: counts, consent needed, one request, no double send', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    c.read(vaultKeyProvider.notifier).open(Uint8List(32));
    await tester.runAsync(() async {
      await c.read(walletProvider.future);
      for (final (type, exp) in [
        (WalletDocType.passport, DateTime(2031)),
        (WalletDocType.residence, DateTime(2025)),
      ]) {
        await c.read(walletProvider.notifier).save(
            type: type, memberId: '', number: 'X1', expiry: exp, note: '', keptFiles: const []);
      }
      await c.read(requestsProvider.future);
    });
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthorityServiceScreen(id: 'verlaengerung'),
      ),
    ));
    await tester.pumpAndSettle();
    // Passport valid; residence expired; Anmeldung, rent, health card missing.
    expect(find.text('معك 1 من 5'), findsOneWidget);
    expect(find.text('منتهية، مو صالحة'), findsOneWidget);
    expect(find.byKey(const Key('auth-add-residence')), findsOneWidget);
    expect(find.byKey(const Key('auth-add-passport')), findsNothing);

    await tester.scrollUntilVisible(find.byKey(const Key('auth-send')), 300);
    await tester.ensureVisible(find.byKey(const Key('auth-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-send')));
    await tester.pumpAndSettle();
    FilledButton go() => tester.widget<FilledButton>(find.byKey(const Key('auth-consent-send')));
    expect(go().onPressed, isNull, reason: 'no send before "موافق"');
    final passId = c.read(walletProvider).value!.firstWhere((d) => d.type == WalletDocType.passport).id;
    await tester.tap(find.byKey(ValueKey('auth-share-$passId')));
    await tester.tap(find.byKey(const Key('auth-agree')));
    await tester.pump();
    await tester.runAsync(() async {
      go().onPressed!();
      for (var i = 0; i < 100 && (c.read(requestsProvider).value ?? const []).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    final reqs = c.read(requestsProvider).value!;
    expect(reqs, hasLength(1));
    final r = reqs.single;
    expect(r.agency, Agency.auslaenderbehoerde);
    expect(r.title, contains('تمديد الإقامة'));
    expect(r.details, contains('جواز السفر – رقم: X1'));
    expect(r.details, contains('• الإقامة'));
    expect(r.title, isNot(contains('Verlängerung')));
    // Sent once: the send button is gone, "افتح الطلب" instead.
    expect(find.byKey(const Key('auth-send')), findsNothing);
    expect(find.byKey(const Key('auth-open-request')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked wallet: no states, unlock button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthorityServiceScreen(id: 'kindergeld'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-unlock')), findsOneWidget);
    expect(find.text('ناقصة'), findsNothing);
    expect(find.byKey(const Key('auth-count')), findsNothing);
  });
}
