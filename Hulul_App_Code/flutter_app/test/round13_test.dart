import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/push.dart';
import 'package:hulul/core/theme/app_theme.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/chat/domain/appointment_mark.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/data/wallet_repository.dart';
import 'package:hulul/features/wallet/ui/quick_add.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('appointment mark: added, found, hidden from people', () {
    final body = forAppointment('b7', 'هاد البوست');
    expect(appointmentOf(body), 'b7');
    expect(withoutAppointmentMark(body), 'هاد البوست');
    expect(appointmentOf('هاد البوست'), isNull);
  });

  test('filter chip labels use dark text and Ice-blue selected text', () {
    final color = buildTheme().chipTheme.labelStyle!.color! as WidgetStateColor;
    expect(color.resolve({}), AppColors.ink);
    expect(color.resolve({WidgetState.selected}), AppColors.primaryStrong);
  });

  testWidgets('a page opened from a notification has a way back', (tester) async {
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('home'))),
      GoRoute(path: '/booking/:id', builder: (_, _) => Scaffold(appBar: AppBar())),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    openRoute(router, '/booking/b1');
    await tester.pumpAndSettle();
    expect(router.canPop(), isTrue);
    openRoute(router, '/booking/b1'); // already on top: not twice
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('my papers: scan, name it, saved; no name = no save', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      paperSourceProvider.overrideWithValue(
          (_, _) async => PickedFile('scan.pdf', Uint8List.fromList([1, 2, 3]))),
    ]);
    addTearDown(c.dispose);
    c.read(vaultKeyProvider.notifier).open(Uint8List(32));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => addPaper(context, ref, memberId: '', camera: true),
              child: const Text('add'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('add'));
    await tester.pumpAndSettle();
    FilledButton save() => tester.widget<FilledButton>(find.byKey(const Key('wallet-name-save')));
    expect(save().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('wallet-name')), 'عقد البيت القديم');
    await tester.pump();
    await tester.runAsync(() async {
      await c.read(walletProvider.future);
      save().onPressed!();
      for (var i = 0; i < 100 && (c.read(walletProvider).value ?? const []).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pump(const Duration(seconds: 1));
    final docs = c.read(walletProvider).value!;
    expect(tester.takeException(), isNull);
    expect(docs.single.title, 'عقد البيت القديم');
    expect(docs.single.type, WalletDocType.other);
    expect(docs.single.files.single.name, 'scan.pdf');
    c.read(vaultKeyProvider.notifier).close();
  });
}
