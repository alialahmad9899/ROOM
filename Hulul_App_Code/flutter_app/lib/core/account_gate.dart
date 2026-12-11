import 'package:flutter/foundation.dart';

import 'app_flavor.dart';

/// "Look first, account to act" (owner 2026-11-24): with a server, everyone
/// may open home, the directory, help numbers, ready messages and the legal
/// pages. Every screen that DOES something or holds personal data needs an
/// account; a new account first gives name + phone (/signup).
/// Without a server (tests, local builds) there is no gate.
class AccountGate extends ChangeNotifier {
  bool _signedIn = false;
  bool? _profileComplete; // null = not known yet: do not block on a guess
  bool? _hasPhone;

  bool get signedIn => _signedIn;
  bool? get profileComplete => _profileComplete;

  void update({required bool signedIn, required bool? profileComplete, bool? hasPhone}) {
    final complete = signedIn ? profileComplete : null;
    final phone = signedIn ? hasPhone : null;
    if (signedIn == _signedIn && complete == _profileComplete && phone == _hasPhone) return;
    _signedIn = signedIn;
    _profileComplete = complete;
    _hasPhone = phone;
    notifyListeners();
  }

  String? redirect(Uri uri) {
    if (isAdminApp && (!_signedIn || uri.path == '/login')) {
      return adminGateRedirect(uri, signedIn: _signedIn);
    }
    return gateRedirect(uri, signedIn: _signedIn, profileComplete: _profileComplete, hasPhone: _hasPhone);
  }
}

/// Screens behind the account (path and everything under it).
const accountPaths = [
  '/requests',
  '/request',
  '/new-request',
  '/case',
  '/bookings',
  '/booking',
  '/arranged',
  '/chat',
  '/talk',
  '/wallet',
  '/consult',
  '/arrange',
  '/interpret',
  '/profile',
  '/plans',
  '/cancel-subscription',
  '/provider',
  '/partner',
  '/office',
  '/clients',
  '/client',
  '/inbox',
];

/// Booking needs a phone number (owner 2026-12-01).
const phonePaths = ['/consult', '/arrange', '/interpret'];

bool needsPhone(String path) => phonePaths.any((p) => path == p || path.startsWith('$p/'));

bool needsAccount(String path) =>
    accountPaths.any((p) => path == p || path.startsWith('$p/'));

/// Where to go instead, or null to go on.
String? gateRedirect(Uri uri,
    {required bool signedIn, required bool? profileComplete, bool? hasPhone}) {
  final path = uri.path;
  if (path == '/signup') return signedIn ? null : '/login';
  if (!needsAccount(path)) return null;
  final from = Uri.encodeComponent(uri.toString());
  if (!signedIn) return '/login?from=$from';
  if (profileComplete == false) return '/signup?from=$from';
  if (hasPhone == false && needsPhone(path)) return '/signup?from=$from';
  return null;
}

/// Admin app, signed out: only the sign-in and the legal pages (owner
/// 2026-11-26: the office app opens with the sign-in, nothing to browse).
/// Signed in and still on the sign-in page -> the dashboard. Owner 2026-12-07:
/// the first sign-in stayed on the sign-in page (the page jumped to '/'
/// before the session reached the gate, the gate sent it back to /login and
/// nothing moved it on), so a second sign-in was needed.
String? adminGateRedirect(Uri uri, {bool signedIn = false}) {
  final path = uri.path;
  if (signedIn) return path == '/login' ? '/' : null;
  if (path == '/login' || path.startsWith('/legal')) return null;
  return '/login';
}

/// Only paths inside the app may come back after sign-in (no open redirect).
String safeFrom(String? from) =>
    (from != null && from.startsWith('/') && !from.startsWith('//')) ? from : '/';
