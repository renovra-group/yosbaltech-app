# YosbalTech App

> Technology that builds solutions.

**Flutter** mobile app (Android + iOS) for the **YosbalTech** brand. It lets
**vendors** (service providers) manage their maintenance contracts, chat with
clients, query an AI assistant, receive push notifications and use Google Maps.

> Code comments and in-repo docs are written in **Spanish** — keep that convention
> when contributing.

---

## Table of contents

- [Tech stack](#tech-stack)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [Environments & credentials](#environments--credentials)
- [Running the app](#running-the-app)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Routing](#routing)
- [Authentication](#authentication)
- [Data layer](#data-layer)
- [Branding & theme](#branding--theme)
- [Internationalization (i18n)](#internationalization-i18n)
- [Testing](#testing)
- [Scripts & verification](#scripts--verification)
- [Related documentation](#related-documentation)

---

## Tech stack

| Layer | Package | Notes |
|---|---|---|
| State | [`flutter_riverpod`](https://pub.dev/packages/flutter_riverpod) 3.x | Providers in `features/<feature>/application/` |
| Navigation | [`go_router`](https://pub.dev/packages/go_router) 17.x | Exposed as `appRouterProvider` |
| Push | [`onesignal_flutter`](https://pub.dev/packages/onesignal_flutter) 5.x | No-op if App ID is still the placeholder |
| Maps | [`google_maps_flutter`](https://pub.dev/packages/google_maps_flutter) 2.x | Per-platform API keys from `.env` |
| HTTP | [`http`](https://pub.dev/packages/http) 1.x | Dio is not used; tests use `MockClient` |
| WebSockets | [`socket_io_client`](https://pub.dev/packages/socket_io_client) 2.x | `/chat` and `/notifications` namespaces |
| Secure storage | [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) 9.x | Tokens and `VendorSession` |
| Env vars | [`flutter_dotenv`](https://pub.dev/packages/flutter_dotenv) 6.x | `.env.dev` / `.env.prod` |
| Typography | [`google_fonts`](https://pub.dev/packages/google_fonts) 8.x | Orbitron + Exo 2 (Technovier fallback) |
| Markdown | [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus) | Renders AI assistant responses |
| Images | [`image_picker`](https://pub.dev/packages/image_picker) + [`flutter_image_compress`](https://pub.dev/packages/flutter_image_compress) | Chat attachments |
| Speech to text | [`speech_to_text`](https://pub.dev/packages/speech_to_text) | Voice input in the AI assistant |
| Permissions | [`permission_handler`](https://pub.dev/packages/permission_handler) | Microphone, camera, location |
| External links | [`url_launcher`](https://pub.dev/packages/url_launcher) | URLs and deep links |
| i18n | Flutter `gen-l10n` | ARB files in `lib/l10n/` |
| Lints | [`flutter_lints`](https://pub.dev/packages/flutter_lints) 6.x | `analysis_options.yaml` |

---

## Requirements

- **Flutter** 3.38+ / **Dart** 3.10+ (`pubspec.yaml` → `environment.sdk: ^3.10.0`)
- **Android**: `minSdk` 23 (required by OneSignal + Google Maps), `compileSdk` from Flutter
- **iOS**: recent Xcode; enable the **Push Notifications** capability on the Runner target
- A **OneSignal** account (for push) and a **Google Cloud** project with Maps SDK enabled

---

## Getting started

```bash
# 1. Clone and install dependencies
flutter pub get

# 2. Copy the env template
cp .env.example .env.dev     # development
cp .env.example .env.prod    # production

# 3. Edit .env.dev / .env.prod with your real credentials
#    (see "Environments & credentials")

# 4. Run the app (dev environment by default)
flutter run
```

---

## Environments & credentials

### Environment selection

The environment is chosen at compile time with `--dart-define=ENV`:

```bash
flutter run --dart-define=ENV=dev     # default
flutter run --dart-define=ENV=prod    # production
```

`AppConfig.environment` (`lib/core/config/app_config.dart`) uses that value to load
`.env.dev` or `.env.prod` via `flutter_dotenv` **before** any service reads
credentials. Priority order:

1. `--dart-define` (build/CI override, **always wins**)
2. `.env.<env>` (runtime, `flutter_dotenv`)
3. Default placeholder (the app degrades gracefully)

### Variables (`.env.example`)

| Variable | Description |
|---|---|
| `ONESIGNAL_APP_ID` | OneSignal App ID for push |
| `API_BASE_URL` | Backend base URL (no trailing slash) |
| `GOOGLE_MAPS_ANDROID_API_KEY` | Google Maps API key for Android |
| `GOOGLE_MAPS_IOS_API_KEY` | Google Maps API key for iOS |

> **Never commit real values.** `.gitignore` excludes `.env.*` except
> `.env.example`. Use `--dart-define` in CI for safe overrides.

### OneSignal

```bash
flutter run --dart-define=ONESIGNAL_APP_ID=your-app-id
```

If `AppConfig.oneSignalAppId` is still the placeholder
(`YOUR_ONESIGNAL_APP_ID`), `NotificationService.init()` returns early — the app
works without push. On iOS you must also enable **Push Notifications** in Xcode
(target Runner > Signing & Capabilities) and configure the APNs cert/key in the
OneSignal dashboard.

On login/logout the app calls
`NotificationService.setExternalUserId(vendorAccountId)` /
`clearExternalUserId()` so OneSignal targets the vendor by
`vendor:<vendorAccountId>`.

### Google Maps

Create the API keys in **Google Cloud Console** (Maps SDK for Android / iOS) and put
them in `.env.*`:

- **Android**: read in `android/app/build.gradle.kts` via
  `manifestPlaceholders["googleMapsApiKey"]` and consumed by `AndroidManifest.xml`
  (fallback `YOUR_GOOGLE_MAPS_ANDROID_API_KEY`).
- **iOS**: read from the bundled `.env` in `ios/Runner/AppDelegate.swift` and passed
  to `GMSServices.provideAPIKey` (fallback `YOUR_GOOGLE_MAPS_IOS_API_KEY`).

`AppConfig.apiBaseUrl` is guaranteed to have **no trailing slash**.

---

## Running the app

```bash
# Development (ENV=dev by default)
flutter run

# Production
flutter run --dart-define=ENV=prod

# Override individual credentials
flutter run --dart-define=ONESIGNAL_APP_ID=xxxx
flutter run --dart-define=API_BASE_URL=https://api.yosbaltech.com
```

### Bootstrap order (`lib/main.dart`)

1. `WidgetsFlutterBinding.ensureInitialized()`
2. `await AppConfig.load()` — loads `.env.<env>` **before** any service
3. `await NotificationService.init()` — OneSignal (no-op if placeholder)
4. `runApp(ProviderScope(child: YosbalTechApp()))`

> Order matters: any service that reads credentials must run **after**
> `AppConfig.load()`.

---

## Architecture

### App

`lib/app.dart` defines `YosbalTechApp` (`ConsumerStatefulWidget`): a
`MaterialApp.router` that watches `appRouterProvider`. It forces `ThemeMode.dark`
(the brand is dark; `AppTheme.light` exists but is not used). It sets up the i18n
delegates and supported locales from the generated `AppLocalizations`. In
`initState` it registers the OneSignal deep-link handler
(`NotificationService.registerOpenHandler`) and, via `ref.listen` on
`notificationsControllerProvider`, shows a global modal when a vendor-link WebSocket
event arrives.

### Feature-sliced

Each feature lives in `lib/features/<feature>/` with the internal layout:

```
features/<feature>/
  presentation/   # widgets/screens
  application/     # Riverpod providers
  data/            # API clients, sockets, storage
  domain/          # models and entities
```

**Current features:**

| Feature | Description |
|---|---|
| `splash` | Splash screen; restores `VendorSession` on cold start |
| `auth` | Login (Customer/Vendor/Admin selector), vendor register, OTP |
| `home` | Main screen after login |
| `vendor_dashboard` | Contracts, company selection, contract/site detail |
| `vendor_links` | Active vendor-links management |
| `vendor_profile` | Vendor profile |
| `messaging` | Client chat (WebSocket `/chat`) |
| `ai_assistant` | AI assistant (chat, history, voice) |
| `notifications` | Push + WebSocket `/notifications` |
| `map` | Google Maps screen |
| `schedule` | Schedule |
| `payroll` | Payroll |
| `legal` | Privacy policy and terms of use |

### Core

`lib/core/` holds cross-cutting utilities:

- `config/app_config.dart` — constants and credentials (`abstract final class`)
- `router/app_router.dart` — `GoRouter` as a provider
- `services/notification_service.dart` — OneSignal (`abstract final class`)
- `theme/` — brand colors and theme
- `ui/` — `AppFeedback` (global toast/modal) and `SkeletonBox`

> `AppConfig`, `NotificationService` and `AppTheme` are `abstract final class` with
> static members — **do not instantiate them**.

### State

**Riverpod 3.x** (`flutter_riverpod`). Providers live in
`features/<feature>/application/`.

---

## Project structure

```
lib/
  main.dart                          # ProviderScope + service init
  app.dart                           # MaterialApp.router + theme + i18n
  core/
    config/app_config.dart           # Constants & credentials (env / dart-define)
    theme/
      app_colors.dart                # Brand palette
      app_theme.dart                 # ThemeData (Orbitron + Exo 2)
    router/app_router.dart           # GoRouter as a Riverpod provider
    services/notification_service.dart   # OneSignal
    ui/
      app_feedback.dart              # Global toast/modal
      skeleton_box.dart              # Loading placeholders
  features/
    ai_assistant/                    # AI assistant (chat, voice, history)
    auth/                            # Login, vendor register, OTP
    home/                            # Main screen
    legal/                           # Privacy policy and terms
    map/                             # Google Maps
    messaging/                       # Client chat (WebSocket)
    notifications/                   # Push + notifications WebSocket
    payroll/                         # Payroll
    schedule/                        # Schedule
    splash/                          # Splash + session restore
    vendor_dashboard/                # Contracts and company selection
    vendor_links/                    # Active vendor-links
    vendor_profile/                  # Vendor profile
  l10n/
    app_en.arb                       # Template (English, default)
    app_es.arb                       # Spanish
    app_localizations*.dart          # Generated classes (committed)
```

---

## Routing

`lib/core/router/app_router.dart` exposes the `GoRouter` as the `appRouterProvider`
Riverpod `Provider`. Route paths are constants in `abstract final class AppRoutes`;
add new routes there and as `AppRoutes` constants. Initial location is `/splash`.

| Route | Constant | Screen |
|---|---|---|
| `/splash` | `AppRoutes.splash` | SplashScreen (plain builder, no transition) |
| `/login` | `AppRoutes.login` | LoginScreen |
| `/vendor/register` | `AppRoutes.vendorRegister` | VendorRegisterScreen |
| `/vendor/verify` | `AppRoutes.vendorVerify` | VendorVerifyOtpScreen (`extra: VendorVerifyArgs`) |
| `/vendor/links` | `AppRoutes.vendorLinks` | VendorLinksScreen |
| `/vendor/select-company` | `AppRoutes.vendorSelectCompany` | SelectCompanyScreen |
| `/vendor/profile` | `AppRoutes.vendorProfile` | VendorProfileScreen |
| `/vendor/contracts/:contractId` | `AppRoutes.vendorContractDetail` | ContractDetailScreen |
| `/vendor/contracts/:contractId/sites/:siteId` | `AppRoutes.vendorContractSiteDetail` | ContractSiteServicesScreen |
| `/` | `AppRoutes.home` | HomeScreen |
| `/chat/:conversationId` | `AppRoutes.chatRoom` | ChatRoomScreen (`extra: ChatConversation?`) |
| `/map` | `AppRoutes.map` | MapScreen (`extra: MapLocationArgs?`) |
| `/legal/privacy-policy` | `AppRoutes.privacyPolicy` | PrivacyPolicyScreen |
| `/legal/terms-of-use` | `AppRoutes.termsOfUse` | TermsOfUseScreen |

### Transitions

- `_fadePage` — 450ms fade for splash/login/home and leaf screens.
- `_slidePage` — 350ms slide + fade for detail/push routes (e.g. chat). Hero
  animations (chat avatar) fly over this transition.
- `SplashScreen` uses a plain `builder` (no custom page).

### Redirect guard

For `/` (home) and `/vendor/select-company` when `userRoleProvider == UserRole.vendor`:

1. If `vendorAuthControllerProvider` has no session → `/login`
2. If there are no active vendor-links → `/vendor/links`
3. If home is hit without an active selected company → `/vendor/select-company`

Wrap any new vendor-only root in this guard.

### Navigation helpers

- `rootNavigatorKey` — exported for deep-link navigation outside the widget tree
  (used by the OneSignal open handler in `app.dart`).
- `goAfterUnfocus(context, location, {extra})` — defers `context.go` one frame after
  `FocusManager.unfocus()`. **Use it when navigating right after a text field loses
  focus** (avoids `TextEditingController used after disposed` and
  `RenderObject still attached when deactivating` errors).

### Arguments

- `vendorVerify` reads `VendorVerifyArgs` from `state.extra`
- `chatRoom` reads `ChatConversation?` from `state.extra`
- `map` reads `MapLocationArgs?` from `state.extra`
- `vendorContractSite` encodes/decodes `siteId` with `Uri.encodeComponent`

---

## Authentication

`lib/features/auth/`:

- **Login** with a role selector: **Customer**, **Vendor**, **Admin**
  (`UserRole` is an enhanced enum with an icon + localized label via `label(l10n)`).
- **Vendor register** + **OTP verification**.
- `userRoleProvider` — Riverpod 3 `Notifier` holding the `UserRole`.
- `VendorSession` (tokens + profile) persisted in `flutter_secure_storage` via
  `TokenStorage` (`data/token_storage.dart`). Splash restores it on cold start.
- `vendorAuthControllerProvider` exposes `validAccessToken()` and `refresh()`.

### Authorized-request pattern

`authorizedVendorRequest` / `authorizedChatRequest` / `authorizedAiRequest` (in each
feature's `application/`) run the request and, on a `401`-shaped exception, refresh
once and retry. **Reuse this pattern** for new authenticated endpoints — don't
hand-roll token handling.

### WebSockets

`ChatSocket` (`/chat` namespace) and `NotificationsSocket` (`/notifications`
namespace) authenticate with `{token: accessToken, subscriberId?}` in the
`OptionBuilder().setAuth(...)` handshake. Sockets are torn down and reopened on
re-login/token refresh to avoid duplicates.

---

## Data layer

- **HTTP** via `package:http` (not Dio). Each feature has its own API client in
  `data/` (`ChatApi`, `VendorDashboardApi`, `AiAssistantApi`, `VendorLinksApi`,
  `VendorProfileApi`, `VendorAuthApi`). The constructor injects `http.Client?` +
  `String? baseUrl` (default `AppConfig.apiBaseUrl`).
- **Tests** inject `MockClient` from `package:http/testing` through those params —
  **never hit the real network in tests**.
- Vendor endpoints are namespaced under `/vendor/tenants/:subscriberId/...` (the
  "vendor mirror"):
  - Chat: `/vendor/tenants/:subscriberId/chat/*`
  - AI: `/vendor/ai`

---

## Branding & theme

Colors defined in `lib/core/theme/app_colors.dart`:

| Color | Hex |
|---|---|
| Primary blue | `#0D62F0` |
| Secondary cyan | `#5BB6D0` |
| Light gray | `#D7D6D9` |
| Dark background | `#0A0E1A` |

The brand font is **Technovier** (not yet available). `app_theme.dart` uses Google
Fonts fallbacks: **Orbitron** (display/headline/titleLarge) + **Exo 2** (body). Input
fields are pill-shaped (`BorderRadius.circular(28)` and `StadiumBorder` buttons) per
the login design reference.

To swap in Technovier once available:

1. Drop the `.ttf`/`.otf` files into `assets/fonts/`
2. Declare the family in `pubspec.yaml` (`flutter.fonts`)
3. Update `lib/core/theme/app_theme.dart`

---

## Internationalization (i18n)

- `l10n.yaml` → ARB files in `lib/l10n/`
- `app_en.arb` is the template (default), `app_es.arb` is Spanish
- Generated classes are committed at `lib/l10n/app_localizations*.dart`
  (non-synthetic) and imported as `package:yosbaltech_app/l10n/app_localizations.dart`
- Regenerate with `flutter gen-l10n` after editing the ARB files
- **New user-facing strings go in both ARB files** (en and es)

---

## Testing

```bash
flutter test                                    # all tests
flutter test test/widget_test.dart              # one file
flutter test --plain-name "test name"           # one test by name
flutter analyze                                 # lint
```

### Test conventions

- `test/widget_test.dart` pumps `ProviderScope(child: YosbalTechApp())`. It **must
  mock `flutter_secure_storage`** via
  `binding.defaultBinaryMessenger.setMockMethodCallHandler` on the
  `plugins.it_nomads.com/flutter_secure_storage` method channel (returns empty
  `readAll`) so splash resolves to "no session → login" without the platform plugin.
- The `pumpPastSplash` helper does `pump(Duration(seconds: 4))` + `pumpAndSettle()`
  — a plain `pumpAndSettle` hangs on the splash's repeating pulse animation.
- **The default test locale is English** (ARB template) — assert on English strings.
  Form fields have stable keys (`Key('login_email')`, `Key('login_password')`).
- API tests (`chat_api_test.dart`, `vendor_dashboard_api_test.dart`,
  `vendor_contract_models_test.dart`, `vendor_dashboard_models_test.dart`,
  `chat_models_test.dart`) inject `http.testing.MockClient` and assert on
  URLs/headers (`Authorization: Bearer …`, `/vendor/tenants/:subscriberId/...`) and
  JSON shape. Follow this pattern for new API clients.

---

## Scripts & verification

There is no CI, no pre-commit hook, and no `Makefile`/task runner. The verification
surface is:

```bash
flutter pub get          # dependencies
flutter gen-l10n         # regenerate AppLocalizations after editing ARB
flutter analyze          # lint / static analysis
flutter test             # test suite
flutter run              # dev (ENV=dev by default)
flutter run --dart-define=ENV=prod        # prod
flutter run --dart-define=ONESIGNAL_APP_ID=xxxx   # override push
```

---

## Related documentation

Spec and backend-contract guides (referenced from code with markers like "§2.6",
"§3.1"):

- `AGENTS.md` — AI-agent guide (current architectural facts)
- `CLAUDE.md` — Claude-Code-focused guide (same facts, slightly older)
- `VENDOR-ONBOARDING-GUIDE.md` — vendor onboarding
- `VENDOR-LINKS-FRONTEND-CHANGES.md` — vendor-links frontend changes
- `CHAT-USERS-GUIDE.md` — client chat guide
- `AI-ASSISTANT-API-GUIDE.md` — AI assistant contract
- `QC-MODULE-API-GUIDE.md` — QC module contract
- `notificaciones-clientes.md` — client notifications
- `chat-ia-mantenimiento-spec.md` — maintenance AI chat spec

> Read these docs before big changes in the corresponding feature.