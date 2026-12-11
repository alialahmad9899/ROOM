/// Server settings, given at build time (never in the code):
///   flutter build web --dart-define=SUPABASE_URL=https://xyz.supabase.co
///                     --dart-define=SUPABASE_ANON_KEY=eyJ...
/// Without them the app runs exactly as today: everything on the device.
/// Only the public key (sb_publishable_... or the old "anon" key) belongs in
/// the app, never a secret key (sb_secret_... / service_role).
/// Local values: flutter_app/server.json (not in git), used with
///   --dart-define-from-file=server.json
library;

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Online payment (Stripe) switched on. Owner 2026-11-24: hidden until the
/// Stripe account is ready; until then every price is paid at the office.
/// Build with --dart-define=PAYMENTS_LIVE=true once Stripe works.
const paymentsLive = bool.fromEnvironment('PAYMENTS_LIVE');

/// True once both values are set and look right.
bool get serverConfigured => isServerConfig(supabaseUrl, supabaseAnonKey);

bool isServerConfig(String url, String key) =>
    url.startsWith('https://') &&
    key.length > 30 &&
    !key.contains('service_role') &&
    !key.startsWith('sb_secret_');
