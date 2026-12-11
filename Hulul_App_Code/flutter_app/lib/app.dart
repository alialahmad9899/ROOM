import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/account_gate.dart';
import 'core/app_flavor.dart';
import 'core/push.dart';
import 'core/router/app_router.dart';
import 'core/server_config.dart';
import 'core/theme/app_theme.dart';
import 'core/vault.dart';
import 'core/western_digits_l10n.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/wrong_app_screen.dart';
import 'features/call/data/call_backend.dart' show IncomingCalls;
import 'features/call/data/native_ring.dart';
import 'features/call/data/call_reminders.dart';
import 'features/consult/data/bookings_repository.dart' show bookingsProvider;
import 'features/call/ui/call_screen.dart' show ActiveCallBar;
import 'features/onboarding/welcome_screen.dart';
import 'features/profile/data/profile_repository.dart';
import 'features/profile/domain/profile_rules.dart';
import 'features/settings/locale_controller.dart';
import 'l10n/app_localizations.dart';

class HululApp extends ConsumerStatefulWidget {
  const HululApp({super.key});

  @override
  ConsumerState<HululApp> createState() => _HululAppState();
}

class _HululAppState extends ConsumerState<HululApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Round 20: back from the background (any screen, not only the wallet
  /// page): the wallet is locked when 5 minutes passed without a touch.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !pickingNow) {
      ref.read(vaultKeyProvider.notifier).checkIdle();
    }
  }

  /// Signed-in account in the wrong app: a short screen with the right app
  /// and a sign-out button, instead of a mixed client/office app.
  Widget? _wrongApp() {
    if (_gate == null || ref.watch(authEmailProvider).value == null) return null;
    final role = ref.watch(myRoleProvider).value;
    if (role == null || roleFitsApp(role)) return null;
    return const WrongAppScreen();
  }

  // Only with a server: no account, no acting (see AccountGate).
  /// A restored session is known BEFORE the first page: the admin app used
  /// to jump to the sign-in and stay there (owner 2026-12-03).
  late final AccountGate? _gate = serverConfigured
      ? (AccountGate()
        ..update(
            signedIn: ref.read(authRepositoryProvider)?.currentEmail != null,
            profileComplete: null))
      : null;

  // First start: the welcome pages, then home.
  late final _router = buildRouter(
      showWelcome: !isAdminApp &&
          !(ref.read(sharedPreferencesProvider).getBool(welcomeSeenKey) ?? false),
      gate: _gate);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    _gate?.dispose();
    super.dispose();
  }

  void _syncGate() {
    final gate = _gate;
    if (gate == null) return;
    final auth = ref.read(authEmailProvider);
    final signedIn =
        (auth.hasValue ? auth.value : ref.read(authRepositoryProvider)?.currentEmail) != null;
    final p = ref.read(profileProvider);
    gate.update(
      signedIn: signedIn,
      profileComplete: (p.hasValue && !p.isLoading)
          ? signupComplete(p.value!, now: DateTime.now())
          : null,
      hasPhone: (p.hasValue && !p.isLoading) ? hasPhone(p.value!) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_gate != null) {
      ref.listen(authEmailProvider, (prev, next) {
        _syncGate();
        if (next.value == null) IncomingCalls.instance.stop();
        // Round 20: a restored session may report its e-mail after the
        // role: start the notifications from here too (start() runs once).
        final role = ref.read(myRoleProvider).value;
        if (next.value != null && role != null && roleFitsApp(role)) {
          Push.instance.start(_router);
        }
        // Signed out: never stay on a page of the old account.
        if (prev?.value != null && next.hasValue && next.value == null) _router.go('/');
      });
      // Notifications and calls start once the account's role is known, and
      // only when the account belongs in this app (client app = clients,
      // admin app = office, 2026-11-26). A wrong pair: this phone is taken
      // off the account's notifications, nothing rings here.
      ref.listen(myRoleProvider, (_, next) {
        final role = next.value;
        if (role == null || ref.read(authEmailProvider).value == null) return;
        if (!roleFitsApp(role)) {
          IncomingCalls.instance.stop();
          Push.instance.detach();
          return;
        }
        // Signed in on a phone: notifications when the office answers.
        Push.instance.start(_router);
        // A call while the app is open (0023).
        if (serverConfigured) {
          IncomingCalls.instance.start((route) => openRoute(_router, route));
          NativeRing.listen((route) => openRoute(_router, route));
        }
      });
      ref.listen(profileProvider, (_, _) => _syncGate());
      // 10 minutes before every call consultation (client: own; office: all).
      ref.listen(bookingsProvider, (_, next) {
        final list = next.value;
        if (list == null) return;
        final t = lookupAppLocalizations(ref.read(localeProvider) ?? const Locale('ar'));
        final office = ref.read(isStaffProvider);
        CallReminders.sync(list,
            title: office ? t.callReminderOffice : t.callReminderTitle,
            body: t.callReminderBody,
            onTap: (route) => openRoute(_router, pushRoute({'route': route})));
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncGate());
    }
    return MaterialApp.router(
      onGenerateTitle: (c) =>
          isAdminApp ? AppLocalizations.of(c).adminAppName : AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Arabic until the person picks another language (owner 2026-11-24:
      // the first screen must be Arabic, also on a German phone).
      locale: ref.watch(localeProvider) ?? const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      // Material lives in package:material_ui since Flutter 3.47; the
      // generated AppLocalizations still lists the old flutter_localizations
      // delegates, which material_ui widgets do not see.
      localizationsDelegates: [
        AppLocalizations.delegate,
        // Arabic date picker etc. with digits 0-9 (owner rule).
        const WesternDigitsMaterialDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Unsupported device language -> Arabic (main audience).
      localeResolutionCallback: (device, supported) =>
          supported.firstWhere((l) => l.languageCode == device?.languageCode,
              orElse: () => const Locale('ar')),
      routerConfig: _router,
      // Android 15+ draws the app under the system bar (edge-to-edge):
      // owner 2026-11-23 could not reach "save" at the bottom. Keep every
      // screen above the system bar.
      // Every tap keeps an open wallet open (idle lock, core/vault.dart).
      builder: (context, child) => Listener(
        onPointerDown: (_) => ref.read(vaultKeyProvider.notifier).touch(),
        onPointerMove: (_) => ref.read(vaultKeyProvider.notifier).touch(),
        onPointerSignal: (_) => ref.read(vaultKeyProvider.notifier).touch(),
        child: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            top: false,
            // A call going on while its screen is closed: green bar on top.
            child: Column(
              children: [
                ActiveCallBar(onOpen: (route) => _router.push(route)),
                Expanded(child: _wrongApp() ?? child ?? const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
