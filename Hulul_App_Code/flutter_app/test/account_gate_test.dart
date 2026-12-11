import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/core/account_gate.dart';
import 'package:hulul/core/push.dart';
import 'package:hulul/features/profile/data/profile.dart';
import 'package:hulul/features/profile/domain/profile_rules.dart';

void main() {
  String? go(String path, {bool signedIn = false, bool? complete}) =>
      gateRedirect(Uri.parse(path), signedIn: signedIn, profileComplete: complete);

  test('looking is free: home, directory, help, ready messages, legal, account tab', () {
    for (final p in ['/', '/directory', '/help', '/letters', '/legal/agb', '/settings', '/login', '/t/AB12']) {
      expect(go(p), isNull, reason: p);
    }
  });

  test('acting needs an account and comes back after sign-in', () {
    expect(go('/requests'), '/login?from=%2Frequests');
    expect(go('/requests/new'), '/login?from=%2Frequests%2Fnew');
    for (final p in ['/chat', '/wallet', '/consult', '/arrange', '/interpret', '/profile', '/plans', '/provider']) {
      expect(go(p), startsWith('/login?from='), reason: p);
    }
    expect(go('/requests', signedIn: true, complete: true), isNull);
    expect(go('/requests', signedIn: true), isNull, reason: 'profile not loaded yet: no guess');
  });

  test('new account gives name + phone first', () {
    expect(go('/consult', signedIn: true, complete: false), '/signup?from=%2Fconsult');
    expect(go('/signup'), '/login');
    expect(go('/signup', signedIn: true, complete: false), isNull);
  });

  test('only app paths come back (no open redirect)', () {
    expect(safeFrom('/requests/new'), '/requests/new');
    expect(safeFrom('https://evil.example'), '/');
    expect(safeFrom('//evil.example'), '/');
    expect(safeFrom(null), '/');
  });

  test('gate tells the router when the account changes', skip: isAdminApp, () {
    final g = AccountGate();
    var calls = 0;
    g.addListener(() => calls++);
    g.update(signedIn: true, profileComplete: false);
    g.update(signedIn: true, profileComplete: false);
    expect(calls, 1);
    expect(g.redirect(Uri.parse('/chat')), '/signup?from=%2Fchat');
    g.update(signedIn: false, profileComplete: true);
    expect(g.profileComplete, isNull);
    expect(g.redirect(Uri.parse('/chat')), '/login?from=%2Fchat');
  });

  test('sign-up needs a name; phone only to book (2026-12-01); birth date only checked when given', () {
    final now = DateTime(2026, 11, 24);
    expect(signupComplete(const Profile(name: 'Malek A', phone: '+49 151 2345678'), now: now), isTrue);
    expect(signupComplete(const Profile(name: 'Malek', phone: '+49 151 2345678'), now: now), isFalse);
    expect(signupComplete(const Profile(name: 'Malek A'), now: now), isTrue);
    expect(signupProblems(const Profile(name: 'Malek A'), now: now, needPhone: true), isNotEmpty);
    expect(signupComplete(const Profile(name: 'Malek A', phone: '12'), now: now), isFalse);
    expect(gateRedirect(Uri.parse('/consult'), signedIn: true, profileComplete: true, hasPhone: false),
        startsWith('/signup'));
    expect(gateRedirect(Uri.parse('/chat'), signedIn: true, profileComplete: true, hasPhone: false), isNull);
    expect(signupComplete(Profile(name: 'Malek A', phone: '0151 234567', birthDate: DateTime(2030)), now: now),
        isFalse);
    expect(signupComplete(const Profile(name: 'Malek A', phone: '0151 234567', insuranceNo: 'X1'), now: now),
        isFalse);
  });

  test('a tapped notification only opens app paths; no Firebase values = no push', () {
    expect(pushRoute({'route': '/chat'}), '/chat');
    expect(pushRoute({'route': 'https://evil.example'}), '/');
    expect(pushRoute({'route': '//evil.example'}), '/');
    expect(pushRoute({}), '/');
    expect(pushConfigured, isFalse);
  });
}
