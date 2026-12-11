import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/account_gate.dart';
import 'package:hulul/core/app_flavor.dart';

// Two apps from one code (2026-11-26). Tests run as the client app (no
// flavor); the admin build is checked by `flutter build apk --flavor admin`
// and on the phone.
void main() {
  test('tests run as the client app', skip: isAdminApp, () {
    expect(isAdminApp, isFalse);
  });

  test('client app: only client accounts fit, office accounts get the notice', skip: isAdminApp, () {
    expect(roleFitsApp('client'), isTrue);
    expect(roleFitsApp('staff'), isFalse);
    expect(roleFitsApp('admin'), isFalse);
  });

  test('admin app signed out: sign-in and legal pages only', () {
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
