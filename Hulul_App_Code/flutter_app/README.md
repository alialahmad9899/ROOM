# Hulul Deutschland – Flutter app

New production app (replaces the HTML prototype in `../prototype`, which stays as the reference for screens, rules and texts).
Phase 1 audit: `../docs/hulul/PROJECT_AUDIT.md`.

## Setup (Windows, this laptop)
- Flutter 3.50.1 stable in `C:\AndroidBuild\flutter`, Android SDK `C:\AndroidBuild\sdk`, JDK 21 `C:\AndroidBuild\jdk`.
- Env: `PUB_CACHE=C:\AndroidBuild\pub-cache`; for Gradle also `TMP=TEMP=C:\AndroidBuild\tmp` and
  `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:\AndroidBuild\tmp` (else "Unable to establish loopback connection").
- `flutter pub get` -> `flutter test` -> `flutter build apk --debug`.
- iOS: needs a Mac or a cloud build (not set up yet).

## Structure (feature-first)
```
lib/
  core/      theme (design tokens), router (GoRouter + bottom nav), widgets (loading/empty/error)
  features/  <feature>/data (models + repository), ui (screens)
  l10n/      app_ar.arb (template), app_de.arb, app_en.arb -> generated AppLocalizations
assets/data/ leipzig.json (OpenStreetMap, ODbL)
```
Rules: no text inside widgets (ARB only), screens never read data sources directly (repository + Riverpod provider), colours/spacing only from `core/theme/app_theme.dart`.

## Notes
- Flutter 3.47+ moved Material to `package:material_ui` and Cupertino to `package:cupertino_ui`. Import those, not `flutter/material.dart`. The generated l10n file still lists the old delegates, so `app.dart` sets the delegates itself.
- No backend yet (owner 2026-11-23: Supabase later). Office services show "In development" and do nothing.

## State
- Design 2026-11-23: navy hero + gold accent (Hulul brand, same as the videos), white cards with soft shadow, font IBM Plex Sans Arabic (OFL, Arabic + Latin).
- 0.1.0 (2026-11-23): theme, 3 languages with RTL/LTR + saved choice, navigation, home, Leipzig directory (search, category, Google Maps link, website), settings. 5 tests pass.
