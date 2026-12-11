Hulul Deutschland - source code (client app + admin app + server)
Date: 2026-12-11

- flutter_app/  : ONE Flutter code base for both apps.
    client: flutter build apk --dart-define-from-file=server.json
    admin : flutter build apk --flavor admin --dart-define=APP_FLAVOR=admin --dart-define-from-file=server.json
  (see flutter_app/README.md for the exact commands)
- supabase/     : database migrations (run in order), Edge Functions, e-mail templates, RLS tests.
- UI redesign baseline: read docs/hulul/REDESIGN_PLAN.md before changing client/admin screens.
  The approved direction is Ice / Modern / Categories / Tech; redesign presentation only and preserve existing integrations.

NOT included on purpose (secrets): server.json (copy server.example.json and fill it),
android/key.properties + release keystore, Firebase admin key, local.properties.
Ask the owner for access; never commit these files.
