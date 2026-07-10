# AGENTS.md

Flutter app (Android+iOS) for the YosbalTech brand. **Code comments and docs are written in Spanish — keep that convention.**

## Toolchain
- Flutter 3.38+ / Dart 3.10+ (see `pubspec.yaml` → `environment.sdk: ^3.10.0`)
- Android `minSdk` 23 (required by OneSignal + Google Maps), `compileSdk` from Flutter
- Lints: `package:flutter_lints` (`analysis_options.yaml` includes `flutter.yaml`)
- i18n: Flutter `gen-l10n` (`l10n.yaml`, ARB in `lib/l10n/`)

## Commands
```bash
flutter pub get
flutter run                                              # dev (ENV=dev default)
flutter run --dart-define=ENV=prod                       # prod env
flutter run --dart-define=ONESIGNAL_APP_ID=xxxx          # override push creds
flutter analyze                                         # lint
flutter test                                            # all tests
flutter test test/widget_test.dart                      # one file
flutter test --plain-name "nombre"                      # one test by name
flutter gen-l10n                                        # regenerate AppLocalizations
```
No CI, no pre-commit hook, no `Makefile`/task runner — the commands above are the only verification surface.

## Bootstrap order (matters)
`lib/main.dart`:
1. `WidgetsFlutterBinding.ensureInitialized()`
2. `await AppConfig.load()` — loads `.env.<env>` via `flutter_dotenv` **before** any service reads creds. Must run before `runApp`.
3. `await NotificationService.init()` — OneSignal; no-op if App ID is still placeholder.
4. `runApp(ProviderScope(child: YosbalTechApp()))`.

## Architecture
- **App**: `lib/app.dart` (`YosbalTechApp`, `ConsumerStatefulWidget`) — `MaterialApp.router` watching `appRouterProvider`. Forced `ThemeMode.dark` (brand is dark; `AppTheme.light` exists but isn't used). Sets up i18n delegates + supported locales from generated `AppLocalizations`. In `initState` it registers the OneSignal deep-link handler (`NotificationService.registerOpenHandler`) and via `ref.listen` on `notificationsControllerProvider` shows a global modal when a vendor-link WebSocket event arrives.
- **Feature-sliced**: `lib/features/<feature>/{presentation,application,data,domain}/`. Features: `ai_assistant`, `auth`, `home`, `legal`, `map`, `messaging`, `notifications`, `schedule`, `splash`, `vendor_dashboard`, `vendor_links`, `vendor_profile`. New screens follow this layout.
- **Core**: `lib/core/` — `config/` (constants + env creds), `router/`, `services/` (OneSignal), `theme/` (brand), `ui/` (`AppFeedback` global toast/modal, `SkeletonBox`). **`AppConfig`, `NotificationService`, `AppTheme` are `abstract final class` with static members** — do not instantiate.
- **State**: Riverpod 3.x (`flutter_riverpod`). Providers live in `features/<feature>/application/`.

### Routing
`lib/core/router/app_router.dart` exposes `GoRouter` as the `appRouterProvider` Riverpod `Provider`. Route paths are constants in `abstract final class AppRoutes`; add new routes there and as `AppRoutes` constants. Initial location `/splash`.
- Two transition helpers: `_fadePage` (450ms fade, splash/login/home/leaf screens) and `_slidePage` (350ms slide+fade, detail/push routes like chat). `SplashScreen` uses a plain builder (no custom page).
- **Redirect guard**: for `/` (home) and `/vendor/select-company` when `userRoleProvider == UserRole.vendor`, it checks `vendorAuthControllerProvider`; unauthenticated → `/login`. If the vendor has no active vendor-links → `/vendor/links`. If home is hit without an active selected company → `/vendor/select-company`. Wrap any new vendor-only root in this guard.
- `rootNavigatorKey` is exported for deep-link navigation outside the widget tree (used by the OneSignal open handler in `app.dart`).
- `goAfterUnfocus(context, location, {extra})` defers `context.go` one frame after `FocusManager.unfocus()`. **Use it when navigating right after a text field loses focus** — navigating in the same frame triggers "TextEditingController used after disposed" + "RenderObject still attached when deactivating" errors (autofill/keyboard teardown race).
- Params: `vendorVerify` reads `VendorVerifyArgs` from `state.extra`; `chatRoom` reads `ChatConversation?` from `state.extra`; `map` reads `MapLocationArgs?` from `state.extra`; `vendorContractSite` URL-encodes/decodes `siteId`.

### Auth (real backend)
- `lib/features/auth/`: login (role selector Customer/Vendor/Admin), vendor register, vendor OTP verify. `userRoleProvider` is a Riverpod 3 `Notifier` holding an enhanced enum `UserRole` (icon + localized label via `label(l10n)`).
- `VendorSession` (tokens + profile) persisted in `flutter_secure_storage` via `TokenStorage` (`lib/features/auth/data/token_storage.dart`). Splash restores it on cold start.
- `vendorAuthControllerProvider` exposes `validAccessToken()` and `refresh()`. The **authorized-request pattern** (`authorizedVendorRequest` / `authorizedChatRequest` / `authorizedAiRequest` in each feature's `application/`) runs the request, and on a `401`-shaped exception refreshes once and retries. Reuse this pattern for new authenticated endpoints — don't hand-roll token handling.
- `NotificationService.setExternalUserId(vendorAccountId)` / `clearExternalUserId()` must be called on login/logout so OneSignal targets the vendor by `vendor:<vendorAccountId>`.

### Data layer
- HTTP via `package:http` (not Dio). Each feature has its own API client in `data/` (e.g. `ChatApi`, `VendorDashboardApi`, `AiAssistantApi`, `VendorLinksApi`, `VendorProfileApi`, `VendorAuthApi`), constructor injects `http.Client?` + `String? baseUrl` (default `AppConfig.apiBaseUrl`). **Tests inject `MockClient` from `package:http/testing`** through these params — never hit the real network in tests.
- Vendor endpoints are namespaced under `/vendor/tenants/:subscriberId/...` (the "vendor mirror"). Chat lives at `/vendor/tenants/:subscriberId/chat/*`, AI at `/vendor/ai`.
- **WebSockets** via `socket_io_client`: `ChatSocket` (`/chat` namespace) and `NotificationsSocket` (`/notifications` namespace). Both auth with `{token: accessToken, subscriberId?}` in the `OptionBuilder().setAuth(...)` handshake. Sockets are torn down + reopened on re-login/token refresh to avoid duplicates.

## Credentials & env (never commit real values)
Priority: `--dart-define` (build/CI override, always wins) → `.env.<env>` (runtime, `flutter_dotenv`) → placeholder default. App degrades gracefully when placeholders are in place.
- Environment selection: `--dart-define=ENV=dev|prod` (default `dev`). `AppConfig.environment` picks `.env.dev` / `.env.prod` to load in `AppConfig.load()`.
- **Versioned**: `.env.example` (template), `.gitignore` excludes `.env.*` except `.env.example`. Keys: `ONESIGNAL_APP_ID`, `API_BASE_URL`, `GOOGLE_MAPS_ANDROID_API_KEY`, `GOOGLE_MAPS_IOS_API_KEY`.
- OneSignal: `AppConfig.oneSignalAppId`. If it still equals `AppConfig.oneSignalPlaceholder` (`YOUR_ONESIGNAL_APP_ID`), `NotificationService.init()` returns early — **preserve this no-op-on-placeholder pattern** when adding new credentials.
- Google Maps Android: read from env in `android/app/build.gradle.kts` via `manifestPlaceholders["googleMapsApiKey"]` (fallback `YOUR_GOOGLE_MAPS_ANDROID_API_KEY`), consumed by `AndroidManifest.xml`.
- Google Maps iOS: read from the bundled `.env` in `ios/Runner/AppDelegate.swift` (fallback `YOUR_GOOGLE_MAPS_IOS_API_KEY`), passed to `GMSServices.provideAPIKey`.
- `AppConfig.apiBaseUrl` is guaranteed without trailing slash.

## Branding / theme
- Colors in `lib/core/theme/app_colors.dart`: primary `#0D62F0`, cyan `#5BB6D0`, light gray `#D7D6D9`, dark bg `#0A0E1A`.
- Brand font is **Technovier**, not yet available. `app_theme.dart` uses Google Fonts fallbacks: Orbitron (display/headline/titleLarge) + Exo 2 (body). Input fields are pill-shaped (`BorderRadius.circular(28)`, `StadiumBorder` buttons) per the login design ref. To swap in Technovier later: drop files into `assets/fonts/`, declare the family in `pubspec.yaml`, update `app_theme.dart`.

## i18n
- `l10n.yaml` → ARB in `lib/l10n/`; `app_en.arb` is the template (default), `app_es.arb` is Spanish. Generated classes are committed at `lib/l10n/app_localizations*.dart` (non-synthetic) and imported as `package:yosbaltech_app/l10n/app_localizations.dart`. Regenerate with `flutter gen-l10n` after editing ARB. **New user-facing strings go in both ARB files.**

## Testing
- `test/widget_test.dart` pumps `ProviderScope(child: YosbalTechApp())`. It **must mock `flutter_secure_storage`** via `binding.defaultBinaryMessenger.setMockMethodCallHandler` on the `plugins.it_nomads.com/flutter_secure_storage` method channel (returns empty `readAll`) so splash resolves to "no session → login" without the platform plugin. The `pumpPastSplash` helper does `pump(Duration(seconds: 4))` then `pumpAndSettle()` — plain `pumpAndSettle` hangs on the splash's repeating pulse animation.
- **Default test locale is English** (ARB template) — assert on English strings. Form fields have stable keys (`Key('login_email')`, `Key('login_password')`).
- API unit tests (`chat_api_test.dart`, `vendor_dashboard_api_test.dart`, `vendor_contract_models_test.dart`, `vendor_dashboard_models_test.dart`, `chat_models_test.dart`) inject `http.testing.MockClient` and assert on URLs/headers (`Authorization: Bearer …`, `/vendor/tenants/:subscriberId/...`) and JSON shape. Follow this pattern for new API clients.

## Existing instruction / spec sources (worth reading before big changes)
- `CLAUDE.md` — Claude-Code-focused guide (same architectural facts, slightly older).
- `README.md` — Spanish user-facing intro, color table, credential setup.
- Feature spec docs (root): `VENDOR-ONBOARDING-GUIDE.md`, `VENDOR-LINKS-FRONTEND-CHANGES.md`, `CHAT-USERS-GUIDE.md`, `AI-ASSISTANT-API-GUIDE.md`, `notificaciones-clientes.md`, `chat-ia-mantenimiento-spec.md`. These describe backend contracts referenced by the data-layer code (sections like "§2.6", "§3.1" in code comments point here).
- `.agents/skills/flutter-ui-ux/` — repo-local UI/UX skill (pinned in `skills-lock.json`); also a global `flutter-expert` skill available.