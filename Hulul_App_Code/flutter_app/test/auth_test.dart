import 'package:hulul/features/auth/account_tile.dart';
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/berlin_time.dart';
import 'package:hulul/core/server_config.dart';
import 'package:hulul/features/auth/auth_repository.dart';
import 'package:hulul/features/auth/login_screen.dart';
import 'package:hulul/features/consents/consent_store.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stand-in for the server: accepts the code 123456 only; passwords kept.
class FakeAuth implements AuthRepository {
  @override
  Future<void> changeEmail(String newEmail) async {}

  final _changes = StreamController<String?>.broadcast();
  String? _email;
  final sent = <String>[];
  final passwords = <String, String>{};
  final confirmed = <String>{};

  @override
  String? get currentEmail => _email;
  @override
  Future<bool> signUp(String email, String password) async {
    passwords[email] = password;
    sent.add(email);
    return true;
  }

  @override
  Future<void> verifySignUp(String email, String code) async {
    if (code != '123456') throw const AuthException(AuthFailure.wrongCode);
    confirmed.add(email);
    signInAs(email);
  }

  @override
  Future<void> resendSignUp(String email) async => sent.add(email);
  @override
  Future<void> sendReset(String email) async => sent.add('reset:$email');
  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {
    if (code != '123456') throw const AuthException(AuthFailure.wrongCode);
    passwords[email] = newPassword;
    signInAs(email);
  }

  @override
  Future<void> signOut() async => _changes.add(_email = null);

  String? newPassword;
  @override
  Future<void> changePassword(String p) async => newPassword = p;

  bool deleted = false;
  @override
  Future<void> deleteAccount() async {
    deleted = true;
    await signOut();
  }

  void signInAs(String email) => _changes.add(_email = email);

  @override
  Future<void> signInWithPassword(String email, String password) async {
    if (passwords[email] != password) throw const AuthException(AuthFailure.wrongPassword);
    if (!confirmed.contains(email)) throw const AuthException(AuthFailure.notConfirmed);
    signInAs(email);
  }
  @override
  Stream<String?> emailChanges() async* {
    yield _email;
    yield* _changes.stream;
  }
}

void main() {
  test('no server keys = no server (and never the service key)', () {
    expect(serverConfigured, isFalse);
    expect(isServerConfig('https://x.supabase.co', 'a' * 40), isTrue);
    expect(isServerConfig('http://x.supabase.co', 'a' * 40), isFalse);
    expect(isServerConfig('https://x.supabase.co', 'service_role${'a' * 40}'), isFalse);
    expect(isServerConfig('https://x.supabase.co', 'sb_publishable_${'a' * 30}'), isTrue);
    expect(isServerConfig('https://x.supabase.co', 'sb_secret_${'a' * 30}'), isFalse);
    // A mail-service failure while sending is never shown as "wrong code".
    expect(authFailureFor('500 Error sending confirmation email', sending: true), AuthFailure.sendFailed);
    expect(authFailureFor('403 Token has expired or is invalid', sending: false), AuthFailure.wrongCode);
    expect(authFailureFor('429 rate limit', sending: true), AuthFailure.tooMany);
  });

  test('checks before asking the server', () {
    expect(emailLooksRight('a@b.de'), isTrue);
    expect(emailLooksRight('a@b'), isFalse);
    expect(codeLooksRight('123456'), isTrue);
    expect(codeLooksRight('12345'), isFalse);
  });

  test('Berlin time: winter +1, summer +2, round trip', () {
    expect(berlinWallToUtc(DateTime(2027, 1, 5, 10)), DateTime.utc(2027, 1, 5, 9));
    expect(berlinWallToUtc(DateTime(2027, 7, 5, 10)), DateTime.utc(2027, 7, 5, 8));
    expect(toBerlinWall(DateTime.utc(2027, 7, 5, 8)), DateTime(2027, 7, 5, 10));
  });

  testWidgets('sign up: password, terms, code; then sign in and reset', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fake = FakeAuth();
    final router = GoRouter(initialLocation: '/login', routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, _) => const Text('home-page')),
      GoRoute(path: '/legal/:d', builder: (_, _) => const SizedBox()),
    ]);
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(fake),
    ]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ));
    // New account.
    await tester.tap(find.byKey(const Key('auth-tab-up')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('auth-email')), 'malek@example.de');
    await tester.enterText(find.byKey(const Key('auth-password')), 'short');
    await tester.ensureVisible(find.byKey(const Key('auth-go')));
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pump();
    expect(fake.sent, isEmpty, reason: 'password too short');
    await tester.enterText(find.byKey(const Key('auth-password')), 'geheim123');
    await tester.ensureVisible(find.byKey(const Key('auth-go')));
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pump();
    expect(fake.sent, isEmpty, reason: 'terms not accepted yet');
    await tester.tap(find.byKey(const Key('auth-terms')));
    await tester.ensureVisible(find.byKey(const Key('auth-go')));
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(fake.sent, ['malek@example.de']);
    await tester.enterText(find.byKey(const Key('auth-code')), '000000');
    await tester.ensureVisible(find.byKey(const Key('auth-go')));
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-code')), findsOneWidget, reason: 'wrong code stays');
    await tester.enterText(find.byKey(const Key('auth-code')), '123456');
    await tester.ensureVisible(find.byKey(const Key('auth-go')));
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(find.text('home-page'), findsOneWidget);
    expect(c.read(termsConsentProvider), isNotNull);
    expect(fake.passwords['malek@example.de'], 'geheim123');
  });

  testWidgets('sign in with password, wrong password, forgot password', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fake = FakeAuth()
      ..passwords['a@b.de'] = 'richtig12'
      ..confirmed.add('a@b.de');
    final router = GoRouter(initialLocation: '/login', routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/', builder: (_, _) => const Text('home-page')),
    ]);
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(fake),
    ]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ));
    final t = await AppLocalizations.delegate.load(const Locale('ar'));
    await tester.enterText(find.byKey(const Key('auth-email')), 'a@b.de');
    await tester.enterText(find.byKey(const Key('auth-password')), 'falsch12');
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(find.text(t.authWrongPassword), findsOneWidget);
    // Forgot -> code + new password -> signed in.
    await tester.tap(find.byKey(const Key('auth-forgot')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(fake.sent, ['reset:a@b.de']);
    await tester.enterText(find.byKey(const Key('auth-code')), '123456');
    await tester.enterText(find.byKey(const Key('auth-password')), 'neues1234');
    await tester.tap(find.byKey(const Key('auth-go')));
    await tester.pumpAndSettle();
    expect(find.text('home-page'), findsOneWidget);
    expect(fake.passwords['a@b.de'], 'neues1234');
  });

  testWidgets('delete account: only after typing the word, then signed out', (tester) async {
    SharedPreferences.setMockInitialValues({'profile_v1': '{"name":"Ahmad Ali"}'});
    final prefs = await SharedPreferences.getInstance();
    final fake = FakeAuth()..signInAs('ahmad@example.de');
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(fake),
    ]);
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
        home: Scaffold(body: Column(children: [AccountTile(), DeleteAccountButton()])),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-delete')));
    await tester.pumpAndSettle();
    final yes = find.byKey(const Key('delete-yes'));
    expect(tester.widget<FilledButton>(yes).onPressed, isNull, reason: 'word not typed yet');
    await tester.enterText(find.byKey(const Key('delete-word')), 'احذف');
    await tester.pump();
    await tester.tap(yes);
    await tester.pumpAndSettle();
    expect(fake.deleted, isTrue);
    expect(prefs.getString('profile_v1'), isNull, reason: 'device copy gone too');
    expect(find.byKey(const Key('account-signin')), findsOneWidget);
  });
}
