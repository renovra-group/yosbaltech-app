# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

YosbalTech App — Flutter app (Android/iOS, minSdk 23) for the YosbalTech brand. Requires Flutter 3.38+ / Dart 3.10+. Code comments and docs are written in Spanish; keep that convention.

## Commands

```bash
flutter pub get                      # install dependencies
flutter run                          # run the app
flutter run --dart-define=ONESIGNAL_APP_ID=xxxx   # run with push credentials
flutter analyze                      # lint (flutter_lints ruleset)
flutter test                         # run all tests
flutter test test/widget_test.dart   # run a single test file
flutter test --plain-name "nombre"   # run a single test by name
```

## Credentials (placeholders by design)

Secrets are never committed; the app degrades gracefully without them:

- **OneSignal**: injected via `--dart-define=ONESIGNAL_APP_ID` into `lib/core/config/app_config.dart`. If the value is still the placeholder `YOUR_ONESIGNAL_APP_ID`, `NotificationService.init()` skips initialization entirely — preserve this pattern when adding new credentials.
- **Google Maps**: API keys are placeholder strings in `android/app/src/main/AndroidManifest.xml` (`YOUR_GOOGLE_MAPS_ANDROID_API_KEY`) and `ios/Runner/AppDelegate.swift` (`YOUR_GOOGLE_MAPS_IOS_API_KEY`).

## Architecture

- `lib/main.dart` initializes services (`NotificationService.init()` for OneSignal) before `runApp`, then wraps everything in a Riverpod `ProviderScope`.
- `lib/app.dart` (`YosbalTechApp`) is a `MaterialApp.router` that watches `appRouterProvider`. Theme mode is forced to dark (`ThemeMode.dark`) because the brand is dark — both `AppTheme.light` and `.dark` exist, but dark is the real theme.
- **Routing**: `lib/core/router/app_router.dart` exposes `GoRouter` as a Riverpod `Provider` (`appRouterProvider`). Route paths are constants in `AppRoutes`. Flow is Splash → Login → Home; login and home use a shared 450ms fade helper (`_fadePage`). Add new routes here and as `AppRoutes` constants.
- **i18n**: official Flutter gen-l10n setup (`l10n.yaml`, ARB files in `lib/l10n/` — `app_en.arb` is the template/default, `app_es.arb` Spanish). Generated classes land in `lib/l10n/app_localizations.dart` (non-synthetic); regenerate with `flutter gen-l10n`. New user-facing strings go in both ARB files.
- **Auth**: UI-only login (`lib/features/auth/`) with a role selector (Customer/Vendor/Admin). The selected role is an enhanced enum (`domain/user_role.dart`, icon in the enum, localized label via `label(l10n)`) stored app-wide in `userRoleProvider` (`application/user_role_provider.dart`, Riverpod 3 `Notifier`). Submit only validates locally and navigates home — backend integration is a TODO.
- **Features**: `lib/features/<feature>/presentation/<feature>_screen.dart` (home, map, splash). New screens follow this folder layout.
- **Core**: `lib/core/` holds cross-cutting code — `config/` (constants + `String.fromEnvironment` credentials), `theme/` (branding), `services/` (OneSignal wrapper). Services and config classes are `abstract final class` with static members.

## Branding / theme

- Colors live in `lib/core/theme/app_colors.dart`: primary blue `#0D62F0`, cyan `#5BB6D0`, light gray `#D7D6D9`, dark background `#0A0E1A`.
- The brand font is **Technovier**, which isn't available yet. `lib/core/theme/app_theme.dart` uses Google Fonts fallbacks: Orbitron for display/headline/titleLarge, Exo 2 for body. When the Technovier files arrive: add to `assets/fonts/`, declare the family in `pubspec.yaml`, update `app_theme.dart`.
- Logo assets (isotipo, horizontal/vertical logos) are in `assets/` and the whole directory is declared in `pubspec.yaml`.

## Testing

Widget tests pump `ProviderScope(child: YosbalTechApp())` and must get past the animated splash first: `pump(Duration(seconds: 4))` then `pumpAndSettle` (plain `pumpAndSettle` alone can hang on the splash's repeating pulse animation). Default test locale is English, so assert on the English ARB strings. Form fields have stable keys (`Key('login_email')`, `Key('login_password')`).
