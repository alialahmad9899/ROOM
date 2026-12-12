# Hulul Germany — Flutter client and administration apps

Hulul is maintained as **one Flutter codebase** that produces two separate Android apps:

- **Client app** — application ID: `de.hulul.deutschland`
- **Administration app** — application ID: `de.hulul.deutschland.admin` (the `.admin` flavor suffix)

Both apps share presentation components, domain rules, repositories and integrations. The active app flavor controls the appropriate navigation and account-role access; do not duplicate the application or bypass the existing flavor checks.

## Required toolchain

- Flutter stable **3.50.1**
- JDK **21**
- Android SDK **37**
- Windows setup used by the project: `C:\AndroidBuild\flutter`, `C:\AndroidBuild\sdk`, and `C:\AndroidBuild\jdk`.

The Flutter package uses the Material and Cupertino packages compatible with Flutter 3.47+ (`material_ui` and `cupertino_ui`).

## Configure the backend safely

The app contains Supabase integration, repositories, migrations, Realtime support and Edge Functions. Runtime server configuration is read from `server.json`.

1. Copy `server.example.json` to `server.json`.
2. Fill in the required project URL and publishable/anonymous client key.
3. Keep the real `server.json` out of Git. Never commit service-role keys, Firebase admin credentials, signing keys, `android/key.properties`, or local SDK paths.

Without server configuration, `main.dart` does not initialize Supabase. This is useful for isolated local UI tests; it is not a production-connected environment.

## Install, analyze and test

Run these commands from `Hulul_App_Code/flutter_app`:

```powershell
flutter pub get
flutter analyze

# Client flavor
flutter test --reporter expanded

# Administration flavor
flutter test --dart-define=APP_FLAVOR=admin --reporter expanded
```

The administration test run is important: it exercises flavor-specific role checks and administration routes that are not covered by the default client test run.

## Build the Android apps

Use the real `server.json` only in the local build environment:

```powershell
# Client app
flutter build apk --flavor client --dart-define-from-file=server.json

# Administration app
flutter build apk --flavor admin --dart-define=APP_FLAVOR=admin --dart-define-from-file=server.json
```

GitHub Actions currently runs static analysis and both Flutter test suites. APK builds are kept out of CI because the hosted runner previously did not provide the Android SDK 37 platform required by this project. A passing test workflow must not be described as a successful APK build.

### Device preview APKs

The `HULUL_PREVIEW=true` environment variable creates isolated package IDs and app labels
(`.preview`) so a preview can be installed beside a production app without replacing it.
The device-preview workflow builds ARM64 client and administration APKs for the TECNO Spark 20C.

These preview APKs intentionally omit `server.json` and Firebase/Supabase build definitions.
They therefore run in the app's local-only mode: online authentication, synchronization and push
notifications are not configured. Without the private upload keystore, the release variant uses
the Android debug signing key. These files are for on-device UI review, not production rollout
or updating a production-signed installation.

## Source layout

- `lib/core/` — app flavor, account gate, router, design tokens and shared widgets.
- `lib/features/<feature>/data/` — models and repository implementations.
- `lib/features/<feature>/domain/` — rules independent of presentation.
- `lib/features/<feature>/ui/` — client and administration screens.
- `lib/l10n/` — Arabic, German and English translations (ARB source files).
- `test/` — domain, widget, workflow and flavor tests.
- `../supabase/` — database migrations, Edge Functions, e-mail templates and RLS tests.

Screens should consume data through the existing Riverpod providers and repository layer. Keep user-facing text in localization resources. Do not access Supabase directly from screen widgets.

## New visual redesign baseline

The previous Ice / Modern / Categories / Tech direction has been cancelled. Do not use the current
`app_theme.dart`, its color aliases, AppCard, spacing/radius tokens, old navigation styling or old
screen layouts as the design source for new work.

Read `../docs/hulul/NEW_DESIGN_RESET.md` before any client or admin UI changes. The approved direction is Personal Assistant for the client, Digital Workspace for the office,
and Editorial for documents and guidance. Follow `../docs/hulul/REDESIGN_PROGRESS.md` for the
implemented and remaining screens. Existing screens may keep their current appearance temporarily
until replaced; this is a migration state, not approval to reuse their visual components.

Preserve current routes, deep links, notification destinations, role checks, form contracts,
providers, repositories, data contracts, payment flows and Supabase behavior.

## Change boundaries

- Work on branch `HLUL`; do not modify or merge into `main` without separate approval.
- Read `../README_FIRST.txt`, `../docs/hulul/NEW_DESIGN_RESET.md`, `../docs/hulul/SCREEN_INVENTORY.md`, and `../docs/hulul/REDESIGN_PROGRESS.md` before changing screens.
- Do not modify Supabase migrations, RLS policies, Edge Functions, schema, authentication or payment behavior as part of a visual redesign.
- Do not claim tests, builds or device checks passed unless they were actually run and their results inspected.
- Do not create or send APKs unless explicitly requested.
