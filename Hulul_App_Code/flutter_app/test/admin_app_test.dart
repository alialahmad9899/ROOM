import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/account_gate.dart';
import 'package:hulul/core/app_flavor.dart';

// CI runs this suite once as the default client app and once with
// APP_FLAVOR=admin. Keep role assertions tied to the flavor under test.
void main() {
  test('tests run as the client app', skip: isAdminApp, () {
    expect(isAdminApp, isFalse);
  });

  test('client app: only client accounts fit, office accounts get the notice', skip: isAdminApp, () {
    expect(roleFitsApp('client'), isTrue);
    expect(roleFitsApp('staff'), isFalse);
    expect(roleFitsApp('admin'), isFalse);
  });

  test('admin app: only office roles fit', skip: !isAdminApp, () {
    expect(isAdminApp, isTrue);
    expect(roleFitsApp('client'), isFalse);
    expect(roleFitsApp('staff'), isTrue);
    expect(roleFitsApp('admin'), isTrue);
  });

  test('admin gate: signed-out users can access only sign-in and legal pages', () {
    expect(adminGateRedirect(Uri.parse('/login')), isNull);
    expect(adminGateRedirect(Uri.parse('/legal/privacy')), isNull);
    expect(adminGateRedirect(Uri.parse('/')), '/login');
    expect(adminGateRedirect(Uri.parse('/office')), '/login');
    expect(adminGateRedirect(Uri.parse('/directory')), '/login');
    // Owner 2026-12-07: first sign-in must leave the sign-in page.
    expect(adminGateRedirect(Uri.parse('/login'), signedIn: true), '/');
    expect(adminGateRedirect(Uri.parse('/'), signedIn: true), isNull);
  });
}
