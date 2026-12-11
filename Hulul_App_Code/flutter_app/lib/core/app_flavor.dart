import 'package:flutter/services.dart' show appFlavor;

/// Two Android apps from one code (owner 2026-11-26: "a separate admin app,
/// the main app stays for clients so nothing gets mixed up"):
///   client = "حلول ألمانيا"        (de.hulul.deutschland)
///   admin  = "حلول – الإدارة"     (de.hulul.deutschland.admin)
/// Android: `flutter build apk --flavor admin`. Web/tests have no flavors:
/// `--dart-define=APP_FLAVOR=admin` does the same there.
const _definedFlavor = String.fromEnvironment('APP_FLAVOR');

bool get isAdminApp => (appFlavor ?? _definedFlavor) == 'admin';

/// The signed-in account belongs in this app: office accounts (staff /
/// admin) only in the admin app, client accounts only in the client app.
/// A wrong pair gets a short screen instead of a mixed app, and that phone
/// gets no notifications or rings for the account.
bool roleFitsApp(String role) =>
    isAdminApp ? const {'staff', 'admin'}.contains(role) : role == 'client';
