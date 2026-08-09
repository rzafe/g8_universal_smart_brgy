# STRAT360 Smart Barangay — Auth UI + BLoC Scaffold

**Date:** 2026-06-03
**Status:** Approved
**Scope:** Build the Landing → Login → Enter MPIN screens with a complete auth
BLoC scaffold, mirroring the `bataan_lgu` project architecture exactly. UI is
pixel-faithful to the supplied mockup; backend API calls are wired but point at
placeholder endpoints (non-functional until the backend is supplied).

---

## 1. Goal

Replicate the three auth screens from the mockup inside the `smart_barangay`
project, using the same architecture, package set, and folder conventions as
`bataan_lgu`:

1. **Landing page** — branded splash with the STRAT360 logo, auto-advances to Login.
2. **Log In** — username entry.
3. **Enter MPIN** — 4-digit PIN entry that drives the auth BLoC.

## 2. Architecture (mirrors `bataan_lgu`)

- **State management:** `flutter_bloc` + `equatable` (BLoC pattern).
- **Routing:** `go_router` with separate `route_paths.dart` / `route_names.dart`.
- **DI:** manual wiring in `app.dart` via `MultiBlocProvider` (no `get_it`).
- **Responsive:** `flutter_screenutil` (`designSize: Size(375, 812)`).
- **Fonts:** `google_fonts` (Poppins) through `AppTheme`.
- **Networking:** `dio`-based `ApiClient.postMultipart(...)` (same SAM multipart
  pattern as bataan), pointing at a placeholder base URL.
- **Storage:** `flutter_secure_storage` wrapper (`SecureStorage`).
- **PIN UI:** `pin_code_fields` for the 4-box MPIN entry.
- **Layout:** Clean Architecture per feature — `data / domain / presentation`.

### Deliberate divergences from bataan
1. **Background:** white scaffold + wavy-line corner artwork from `assets/images/bg1.png`
   (both corners → Landing) and `assets/images/bg2.png` (top-right corner →
   Login + MPIN), instead of bataan's blue mesh-gradient `AppBackground`.
2. **Auth contract:** **username + 4-digit MPIN** (mockup) instead of bataan's
   mobile-number + 6-digit PIN. Same architectural shape, adapted field names.
3. **API endpoints:** placeholder / `TODO` — the scaffold compiles and the UI
   flows, but login does not hit a real backend yet.

## 3. Brand palette (`AppConfig`)

| Token             | Value      | Usage                                   |
|-------------------|------------|-----------------------------------------|
| `primaryColor`    | `#1F3C88`  | Navy — titles, logo ring, focus borders |
| `secondaryColor`  | `#16306B`  | Deeper navy                             |
| `accentColor`     | `#EE7218`  | Orange — CTA buttons, "PIN" highlight   |
| `errorColor`      | `#E53935`  | Errors                                  |
| `scaffoldLight`   | `#FFFFFF`  | White background                        |
| Input fill        | `grey50`   | Grey filled text fields                 |

## 4. File structure to create

```
lib/
├── main.dart                          # rewritten: orientation + runApp(SmartBarangayApp)
├── app.dart                           # MultiBlocProvider + MaterialApp.router
├── config/
│   ├── app_config.dart                # brand colors, app name, API placeholders
│   ├── routes/app_router.dart
│   ├── routes/route_paths.dart
│   ├── routes/route_names.dart
│   ├── theme/app_theme.dart
│   ├── theme/app_colors.dart
│   └── theme/app_text_styles.dart
├── core/
│   ├── network/api_client.dart        # Dio multipart client (TODO base URL)
│   ├── error/exceptions.dart
│   ├── utils/secure_storage.dart
│   ├── utils/validators.dart
│   └── widgets/
│       ├── app_background.dart        # white + bg1/bg2 wavy corners (variant-based)
│       ├── app_button.dart            # orange gradient CTA
│       └── app_text_field.dart
└── features/
    ├── splash/splash_view.dart        # the "landing page"
    └── auth/
        ├── data/datasources/auth_remote_datasource.dart
        ├── data/repositories/auth_repository_impl.dart
        ├── domain/repositories/auth_repository.dart
        └── presentation/
            ├── bloc/auth_bloc.dart
            ├── bloc/auth_event.dart
            ├── bloc/auth_state.dart
            └── views/
                ├── login_view.dart
                └── mpin_view.dart
```

## 5. Screens

### 5.1 Landing (`splash_view.dart`, route `/splash`, initial)
- `AppBackground(variant: dualCorner)` → white + `bg1.png`.
- Centered STRAT360 logo (`assets/logo/app_logo.png`), fade-in.
- Auto-navigates to `/login` after ~2.5s (`AppConfig.splashDuration`).

### 5.2 Log In (`login_view.dart`, route `/login`)
- `AppBackground(variant: topCorner)` → white + `bg2.png`.
- Logo, **"Log In"** title (navy, bold), subtitle "Enter your registered username".
- Grey `AppTextField` for username (hint "username").
- Row: "Remember me" checkbox (left) + "Forgot your **PIN**?" link (PIN in orange).
- "Sign Up" text link (navigates to a stub).
- Orange **"Continue"** `AppButton` → `context.go('/mpin', extra: {'username': ...})`.

### 5.3 Enter MPIN (`mpin_view.dart`, route `/mpin`)
- `AppBackground(variant: topCorner)` + back arrow (top-left) → `context.pop()`.
- Logo, **"Enter MPIN"** title (navy), subtitle "Enter your PIN".
- Username pill (read-only) with a swap/switch-account icon on the right →
  returns to `/login`.
- 4-box MPIN entry (`pin_code_fields`).
- Orange **"Log in"** `AppButton` → dispatches `LoginRequested(username, mpin)`.
- `BlocListener<AuthBloc>`: `AuthError` → error snackbar; `AuthAuthenticated` →
  navigate to placeholder `/dashboard`.
- `BlocBuilder<AuthBloc>`: button shows spinner while `AuthLoading`.

## 6. State flow (BLoC)

- **Events:** `CheckAuthStatus`, `LoginRequested(username, mpin)`, `LogoutRequested`.
- **States:** `AuthInitial`, `AuthLoading`, `AuthAuthenticated`,
  `AuthUnauthenticated`, `AuthError(message)`.
- `LoginRequested` → `AuthRepository.login` → `AuthRemoteDataSource.login` →
  `ApiClient.postMultipart('login', {username, mpin})` (TODO endpoint). On
  `status == true` emit `AuthAuthenticated`, else `AuthError`.

## 7. Out of scope (stubbed, navigable)

- Sign Up screen, Forgot PIN flow, biometric unlock — minimal stub views or
  `TODO`s so navigation resolves and the project compiles.
- Real dashboard — a placeholder `/dashboard` route so post-login navigation
  has a target.

## 8. Verification

- `flutter pub get` succeeds.
- `flutter analyze` is clean (no errors).
- Manual: Landing auto-advances → Login → enter username → Continue → MPIN →
  enter 4 digits → Log in shows a loading spinner (then an error snackbar, since
  the endpoint is a placeholder — expected).
