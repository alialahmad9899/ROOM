Hulul Deutschland - source code (client app + admin app + server)
Date: 2026-12-12

- flutter_app/  : ONE Flutter code base for both apps.
    client: flutter build apk --flavor client --dart-define-from-file=server.json
    admin : flutter build apk --flavor admin --dart-define=APP_FLAVOR=admin --dart-define-from-file=server.json
  (see flutter_app/README.md for the exact commands)
- supabase/     : database migrations (run in order), Edge Functions, e-mail templates, RLS tests.
- UI redesign baseline: read docs/hulul/NEW_DESIGN_RESET.md before changing any client/admin screen.
  Also read docs/hulul/SCREEN_INVENTORY.md when mapping current UI files and routes.
  Review docs/hulul/DESIGN_DIRECTION_STUDIES.md and its visual board before selecting or implementing the new design direction.
  The previous Ice / Modern / Categories / Tech direction is cancelled and must not be used as the design baseline.
  Redesign every screen as a fresh product experience; preserve the existing server, data, auth, role and payment contracts.

NOT included on purpose (secrets): server.json (copy server.example.json and fill it),
android/key.properties + release keystore, Firebase admin key, local.properties.
Ask the owner for access; never commit these files.
