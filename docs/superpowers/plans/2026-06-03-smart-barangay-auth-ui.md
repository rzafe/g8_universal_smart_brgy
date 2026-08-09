# Smart Barangay Auth UI + BLoC Scaffold Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Landing → Login → Enter MPIN screens in `smart_barangay` with a complete auth BLoC scaffold, mirroring `bataan_lgu`'s architecture.

**Architecture:** Clean Architecture, feature-first. `flutter_bloc` state management, `go_router` navigation, manual DI in `app.dart`, `flutter_screenutil` + Poppins via `google_fonts`. Auth vertical slice: view → bloc → repository → datasource → `ApiClient` (placeholder endpoints). White background with wavy-corner artwork (`bg1.png`/`bg2.png`) instead of bataan's blue mesh gradient. Auth contract is username + 4-digit MPIN.

**Tech Stack:** Flutter, flutter_bloc, equatable, go_router, dio, flutter_secure_storage, flutter_screenutil, google_fonts, pin_code_fields.

**Reference project (copy-adapt source):** `C:\Users\rick\AndroidStudioProject\FlutterProject\UniversalAppLGUProject\bataan_lgu`

**Verification gate (every task):** `flutter analyze` reports no errors. The final task adds a manual run-through.

---

## File structure

```
lib/
├── main.dart                          # rewritten
├── app.dart                           # NEW — MultiBlocProvider + MaterialApp.router
├── config/
│   ├── app_config.dart                # NEW — STRAT360 brand + API placeholders
│   ├── routes/{app_router,route_paths,route_names}.dart   # NEW
│   └── theme/{app_theme,app_colors,app_text_styles}.dart  # NEW
├── core/
│   ├── network/api_client.dart        # NEW — copy from bataan, placeholder base URL
│   ├── error/exceptions.dart          # NEW — copy from bataan
│   ├── utils/{secure_storage,validators}.dart  # NEW
│   └── widgets/{app_background,app_button,app_text_field}.dart  # NEW
└── features/
    ├── splash/splash_view.dart        # NEW — landing page
    └── auth/
        ├── data/datasources/auth_remote_datasource.dart   # NEW
        ├── data/repositories/auth_repository_impl.dart    # NEW
        ├── domain/repositories/auth_repository.dart       # NEW
        └── presentation/
            ├── bloc/{auth_bloc,auth_event,auth_state}.dart  # NEW
            └── views/{login_view,mpin_view}.dart            # NEW
```

---

## Task 1: Dependencies

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add dependencies** under `dependencies:` (keep existing `flutter`, `cupertino_icons`):

```yaml
  # UI & Design
  google_fonts: ^6.2.1
  flutter_screenutil: ^5.9.3
  flutter_animate: ^4.5.2

  # State Management
  flutter_bloc: ^9.1.0
  equatable: ^2.0.7

  # Routing
  go_router: ^14.8.1

  # Networking
  dio: ^5.7.0

  # Storage & Security
  flutter_secure_storage: ^9.2.4

  # Auth
  pin_code_fields: ^8.0.1
```

- [ ] **Step 2: Run** `flutter pub get`. Expected: resolves without conflict (SDK is `^3.10.7`, all versions compatible).

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: add bloc/go_router/dio/screenutil deps for auth UI"
```

---

## Task 2: Config — AppConfig (brand + API placeholders)

**Files:**
- Create: `lib/config/app_config.dart`

- [ ] **Step 1: Write the file**

```dart
import 'package:flutter/material.dart';

/// Central configuration for the STRAT360 Smart Barangay app.
/// Change these values to rebrand.
class AppConfig {
  AppConfig._();

  // ─── App Identity ──────────────────────────────────────────────
  static const String appName = 'STRAT360 Smart Barangay';
  static const String appTagline = 'Smart Barangay';
  static const String appVersion = '1.0.0';

  // ─── Colors (STRAT360 brand: navy + orange) ────────────────────
  static const Color primaryColor = Color(0xFF1F3C88); // Navy blue
  static const Color secondaryColor = Color(0xFF16306B); // Deeper navy
  static const Color accentColor = Color(0xFFEE7218); // Brand orange
  static const Color errorColor = Color(0xFFE53935);
  static const Color successColor = Color(0xFF43A047);
  static const Color warningColor = Color(0xFFFFA726);

  static const Color gradientStart = Color(0xFF1F3C88);
  static const Color gradientEnd = Color(0xFF16306B);

  // Backgrounds
  static const Color scaffoldLight = Colors.white;
  static const Color scaffoldDark = Color(0xFF121212);
  static const Color cardLight = Colors.white;
  static const Color cardDark = Color(0xFF1E1E1E);

  // ─── Feature Toggles ──────────────────────────────────────────
  static const bool enableDarkMode = false;

  // ─── API Configuration (PLACEHOLDER — fill in real backend) ────
  // TODO: replace with the Smart Barangay API Gateway URL.
  static const String apiBaseUrl = 'https://example.invalid';
  static const String loginPath = '/';
  static const String postPath = '/';
  static const String dbName = 'smart_barangay_360_db';

  // ─── UI Constants ─────────────────────────────────────────────
  static const double borderRadius = 16.0;
  static const double cardBorderRadius = 20.0;
  static const double buttonHeight = 56.0;
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration splashDuration = Duration(milliseconds: 2500);

  // ─── Auth contract ────────────────────────────────────────────
  static const int mpinLength = 4;
}
```

- [ ] **Step 2: Run** `flutter analyze lib/config/app_config.dart`. Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/config/app_config.dart
git commit -m "feat: add AppConfig with STRAT360 brand palette"
```

---

## Task 3: Theme — colors, text styles, theme

**Files:**
- Create: `lib/config/theme/app_colors.dart`
- Create: `lib/config/theme/app_text_styles.dart`
- Create: `lib/config/theme/app_theme.dart`

- [ ] **Step 1: `app_colors.dart`** — copy from `bataan_lgu/lib/config/theme/app_colors.dart`, then make these changes: remove the `bataanGold` / `districtGold` lines, and change `ctaGradient` to use the orange accent. Final content:

```dart
import 'package:flutter/material.dart';
import '../app_config.dart';

class AppColors {
  AppColors._();

  // Primary palette
  static const Color primary = AppConfig.primaryColor;
  static Color primaryLight = AppConfig.primaryColor.withValues(alpha: 0.1);
  static Color primaryMedium = AppConfig.primaryColor.withValues(alpha: 0.3);

  // Secondary
  static const Color secondary = AppConfig.secondaryColor;
  static const Color accent = AppConfig.accentColor;

  // Status
  static const Color error = AppConfig.errorColor;
  static const Color success = AppConfig.successColor;
  static const Color warning = AppConfig.warningColor;

  // Neutral palette
  static const Color white = Colors.white;
  static const Color black = Color(0xFF1A1A2E);
  static const Color grey50 = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey800 = Color(0xFF424242);
  static const Color grey900 = Color(0xFF212121);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [AppConfig.gradientStart, AppConfig.gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFEE7218), Color(0xFFD55F0C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// CTA button gradient — brand orange.
  static const LinearGradient ctaGradient = accentGradient;

  // Shadows
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get mediumShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.15),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];
}
```

- [ ] **Step 2: `app_text_styles.dart`** — copy `bataan_lgu/lib/config/theme/app_text_styles.dart` verbatim (it only depends on `AppColors` and `google_fonts`, both present). No changes needed.

- [ ] **Step 3: `app_theme.dart`** — copy `bataan_lgu/lib/config/theme/app_theme.dart` verbatim. It references only `AppConfig` + `AppColors` + `google_fonts`, all present. No changes needed.

- [ ] **Step 4: Run** `flutter analyze lib/config/theme/`. Expected: no errors.

- [ ] **Step 5: Commit**

```bash
git add lib/config/theme/
git commit -m "feat: add theme (colors, text styles, AppTheme)"
```

---

## Task 4: Core infra — exceptions, ApiClient, SecureStorage, validators

**Files:**
- Create: `lib/core/error/exceptions.dart`
- Create: `lib/core/network/api_client.dart`
- Create: `lib/core/utils/secure_storage.dart`
- Create: `lib/core/utils/validators.dart`

- [ ] **Step 1: `exceptions.dart`** — minimal version (bataan's also defines unused types). Write:

```dart
class ServerException implements Exception {
  final String message;
  final int? statusCode;
  ServerException({required this.message, this.statusCode});

  @override
  String toString() => message;
}

class CacheException implements Exception {
  final String message;
  CacheException({required this.message});
}
```

- [ ] **Step 2: `api_client.dart`** — copy from `bataan_lgu/lib/core/network/api_client.dart`, with two edits:
  1. Replace the import `import '../utils/helpers.dart';` and every `printDebug(...)` call with `debugPrint(...)` (add `import 'package:flutter/foundation.dart';`). This drops the bataan-only `helpers.dart` dependency.
  2. Leave `AppConfig.apiBaseUrl` as-is (it now points at the placeholder).
  Everything else (Dio setup, retry interceptor, `postMultipart`, `_handleDioError`) stays identical.

- [ ] **Step 3: `secure_storage.dart`** — copy from `bataan_lgu/lib/core/utils/secure_storage.dart`, then trim to what auth needs: keep token/userId/userData/`isLoggedIn`/`clearAll`/`setRememberedMobile`/`getRememberedMobile`. Remove `biometric`, `applicantProfile`, and `biometricPin` members (not used in this scaffold). Final content:

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _userDataKey = 'user_data';
  static const String _rememberedUsernameKey = 'remembered_username';

  static Future<void> saveToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  static Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  static Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }

  static Future<void> saveUserData(String json) async {
    await _storage.write(key: _userDataKey, value: json);
  }

  static Future<String?> getUserData() async {
    return await _storage.read(key: _userDataKey);
  }

  // Remembered username (for the "Remember me" checkbox on login).
  static Future<void> setRememberedUsername(String? username) async {
    if (username == null || username.isEmpty) {
      await _storage.delete(key: _rememberedUsernameKey);
    } else {
      await _storage.write(key: _rememberedUsernameKey, value: username);
    }
  }

  static Future<String?> getRememberedUsername() async {
    return await _storage.read(key: _rememberedUsernameKey);
  }

  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  static Future<bool> isLoggedIn() async {
    final id = await getUserId();
    final data = await getUserData();
    return id != null && id.isNotEmpty && data != null && data.isNotEmpty;
  }
}
```

- [ ] **Step 4: `validators.dart`** — write a trimmed version (username + mpin):

```dart
import '../../config/app_config.dart';

class Validators {
  Validators._();

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3) return 'Username must be at least 3 characters';
    return null;
  }

  static String? mpin(String? value) {
    if (value == null || value.isEmpty) return 'PIN is required';
    if (value.length != AppConfig.mpinLength) {
      return 'PIN must be ${AppConfig.mpinLength} digits';
    }
    return null;
  }

  static String? required(String? value, [String fieldName = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }
}
```

- [ ] **Step 5: Run** `flutter analyze lib/core/`. Expected: no errors.

- [ ] **Step 6: Commit**

```bash
git add lib/core/error/ lib/core/network/ lib/core/utils/
git commit -m "feat: add core infra (ApiClient, SecureStorage, validators)"
```

---

## Task 5: Core widgets — AppBackground (white + wavy corners)

**Files:**
- Create: `lib/core/widgets/app_background.dart`

- [ ] **Step 1: Write the file** — this is the key divergence from bataan. White scaffold with a full-bleed background image. `dualCorner` → `bg1.png` (top-right + bottom-left waves, for Landing); `topCorner` → `bg2.png` (top-right waves only, for Login/MPIN).

```dart
import 'package:flutter/material.dart';

/// Background variants for the auth flow.
/// - [dualCorner] paints `bg1.png` (waves in top-right AND bottom-left) — Landing.
/// - [topCorner]  paints `bg2.png` (waves in top-right only) — Login / MPIN.
enum BackgroundVariant { dualCorner, topCorner }

class AppBackground extends StatelessWidget {
  final Widget child;
  final BackgroundVariant variant;

  const AppBackground({
    super.key,
    required this.child,
    this.variant = BackgroundVariant.topCorner,
  });

  String get _asset => switch (variant) {
        BackgroundVariant.dualCorner => 'assets/images/bg1.png',
        BackgroundVariant.topCorner => 'assets/images/bg2.png',
      };

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: Image.asset(
              _asset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
```

- [ ] **Step 2: Run** `flutter analyze lib/core/widgets/app_background.dart`. Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/core/widgets/app_background.dart
git commit -m "feat: add AppBackground with wavy-corner artwork"
```

---

## Task 6: Core widgets — AppButton, AppTextField

**Files:**
- Create: `lib/core/widgets/app_button.dart`
- Create: `lib/core/widgets/app_text_field.dart`

- [ ] **Step 1: `app_button.dart`** — copy `bataan_lgu/lib/core/widgets/app_button.dart` verbatim. It depends only on `AppColors` (now orange `ctaGradient`) + `AppConfig` + `google_fonts`. No changes needed — the CTA renders orange automatically.

- [ ] **Step 2: `app_text_field.dart`** — copy `bataan_lgu/lib/core/widgets/app_text_field.dart` verbatim. Depends only on `AppColors` + `AppConfig` + `google_fonts`. No changes needed.

- [ ] **Step 3: Run** `flutter analyze lib/core/widgets/`. Expected: no errors.

- [ ] **Step 4: Commit**

```bash
git add lib/core/widgets/app_button.dart lib/core/widgets/app_text_field.dart
git commit -m "feat: add AppButton and AppTextField widgets"
```

---

## Task 7: Auth domain + data layers

**Files:**
- Create: `lib/features/auth/domain/repositories/auth_repository.dart`
- Create: `lib/features/auth/data/datasources/auth_remote_datasource.dart`
- Create: `lib/features/auth/data/repositories/auth_repository_impl.dart`

- [ ] **Step 1: `auth_repository.dart`** (trimmed contract: login + session):

```dart
abstract class AuthRepository {
  Future<Map<String, dynamic>> login({
    required String username,
    required String mpin,
  });
  Future<void> logout();
  Future<bool> isLoggedIn();
}
```

- [ ] **Step 2: `auth_remote_datasource.dart`** (mirrors bataan's multipart pattern, username/mpin fields):

```dart
import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSource(this._apiClient);

  /// Login via the SAM multipart pattern: POST loginPath, endpoint='login'.
  /// TODO: confirm endpoint name + field names against the real backend.
  Future<Map<String, dynamic>> login({
    required String username,
    required String mpin,
  }) async {
    final response = await _apiClient.postMultipart(
      AppConfig.loginPath,
      endpoint: 'login',
      dbName: AppConfig.dbName,
      fields: {
        'username': username,
        'mpin': mpin,
      },
    );
    return response;
  }
}
```

- [ ] **Step 3: `auth_repository_impl.dart`** (persists session on success, mirrors bataan):

```dart
import 'dart:convert';

import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../../../../core/utils/secure_storage.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> login({
    required String username,
    required String mpin,
  }) async {
    final response =
        await _remoteDataSource.login(username: username, mpin: mpin);
    if (response['status'] == true) {
      await SecureStorage.saveToken(response['jwt'] ?? '');
      await SecureStorage.saveUserId(response['user_profile_id'] ?? '');
      final userData = response['data'];
      if (userData != null) {
        await SecureStorage.saveUserData(jsonEncode(userData));
      }
    }
    return response;
  }

  @override
  Future<void> logout() async {
    await SecureStorage.clearAll();
  }

  @override
  Future<bool> isLoggedIn() async {
    return await SecureStorage.isLoggedIn();
  }
}
```

- [ ] **Step 4: Run** `flutter analyze lib/features/auth/data lib/features/auth/domain`. Expected: no errors.

- [ ] **Step 5: Commit**

```bash
git add lib/features/auth/domain/ lib/features/auth/data/
git commit -m "feat: add auth domain + data layers (username/mpin login)"
```

---

## Task 8: Auth BLoC

**Files:**
- Create: `lib/features/auth/presentation/bloc/auth_event.dart`
- Create: `lib/features/auth/presentation/bloc/auth_state.dart`
- Create: `lib/features/auth/presentation/bloc/auth_bloc.dart`

- [ ] **Step 1: `auth_event.dart`**

```dart
import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthStatus extends AuthEvent {}

class LoginRequested extends AuthEvent {
  final String username;
  final String mpin;
  const LoginRequested({required this.username, required this.mpin});

  @override
  List<Object> get props => [username, mpin];
}

class LogoutRequested extends AuthEvent {}
```

- [ ] **Step 2: `auth_state.dart`**

```dart
import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final Map<String, dynamic> userData;
  final String userProfileId;
  final String username;

  const AuthAuthenticated({
    required this.userData,
    required this.userProfileId,
    required this.username,
  });

  @override
  List<Object> get props => [userProfileId, username];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object> get props => [message];
}
```

- [ ] **Step 3: `auth_bloc.dart`**

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc(this._authRepository) : super(AuthInitial()) {
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginRequested>(_onLogin);
    on<LogoutRequested>(_onLogout);
  }

  Future<void> _onCheckAuthStatus(
      CheckAuthStatus event, Emitter<AuthState> emit) async {
    final isLoggedIn = await _authRepository.isLoggedIn();
    emit(isLoggedIn ? AuthUnauthenticated() : AuthUnauthenticated());
  }

  Future<void> _onLogin(
      LoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await _authRepository.login(
        username: event.username,
        mpin: event.mpin,
      );
      if (response['status'] == true) {
        emit(AuthAuthenticated(
          userData: response['data'] ?? {},
          userProfileId: response['user_profile_id'] ?? '',
          username: event.username,
        ));
      } else {
        emit(AuthError(response['message'] ?? 'Login failed'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogout(
      LogoutRequested event, Emitter<AuthState> emit) async {
    await _authRepository.logout();
    emit(AuthUnauthenticated());
  }
}
```

- [ ] **Step 4: Run** `flutter analyze lib/features/auth/presentation/bloc/`. Expected: no errors.

- [ ] **Step 5: Commit**

```bash
git add lib/features/auth/presentation/bloc/
git commit -m "feat: add AuthBloc (login/logout/check-status)"
```

---

## Task 9: Routes

**Files:**
- Create: `lib/config/routes/route_paths.dart`
- Create: `lib/config/routes/route_names.dart`
- Create: `lib/config/routes/app_router.dart`

> Note: `dashboard` is a placeholder route (a stub `Scaffold`) so post-login navigation has a target. `signup` and `forgotPin` are placeholder routes for the Login screen's links.

- [ ] **Step 1: `route_paths.dart`**

```dart
class RoutePaths {
  RoutePaths._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String mpin = '/mpin';
  static const String signup = '/signup';
  static const String forgotPin = '/forgot-pin';
  static const String dashboard = '/dashboard';
}
```

- [ ] **Step 2: `route_names.dart`**

```dart
class RouteNames {
  RouteNames._();

  static const String splash = 'splash';
  static const String login = 'login';
  static const String mpin = 'mpin';
  static const String signup = 'signup';
  static const String forgotPin = 'forgot-pin';
  static const String dashboard = 'dashboard';
}
```

- [ ] **Step 3: `app_router.dart`** — splash/login/mpin point at real views (built in Tasks 10–11); signup/forgotPin/dashboard are inline placeholder scaffolds.

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'route_names.dart';
import 'route_paths.dart';
import '../../features/splash/splash_view.dart';
import '../../features/auth/presentation/views/login_view.dart';
import '../../features/auth/presentation/views/mpin_view.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: RoutePaths.splash,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashView(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: RoutePaths.mpin,
        name: RouteNames.mpin,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MpinView(username: extra?['username'] ?? '');
        },
      ),
      GoRoute(
        path: RoutePaths.signup,
        name: RouteNames.signup,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Sign Up'),
      ),
      GoRoute(
        path: RoutePaths.forgotPin,
        name: RouteNames.forgotPin,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Forgot PIN'),
      ),
      GoRoute(
        path: RoutePaths.dashboard,
        name: RouteNames.dashboard,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Dashboard'),
      ),
    ],
  );
}

/// Stub for screens outside this scaffold's scope.
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title — coming soon')),
    );
  }
}
```

- [ ] **Step 4:** Do not analyze yet — `login_view.dart`/`mpin_view.dart`/`splash_view.dart` don't exist until Tasks 10–11, so analyze will report missing imports. Proceed to Task 10. (Commit happens in Task 11 once views exist.)

---

## Task 10: Splash (landing) + Login views

**Files:**
- Create: `lib/features/splash/splash_view.dart`
- Create: `lib/features/auth/presentation/views/login_view.dart`

- [ ] **Step 1: `splash_view.dart`** — the landing page.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';
import '../../config/routes/route_paths.dart';
import '../../core/widgets/app_background.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(AppConfig.splashDuration);
    if (!mounted) return;
    context.go(RoutePaths.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        variant: BackgroundVariant.dualCorner,
        child: Center(
          child: Image.asset(
            'assets/logo/app_logo.png',
            width: 200.w,
          ).animate().fadeIn(duration: 600.ms).scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1, 1),
              ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: `login_view.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  bool _rememberMe = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.go(
      RoutePaths.mpin,
      extra: {'username': _usernameController.text.trim()},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        variant: BackgroundVariant.topCorner,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Column(
              children: [
                SizedBox(height: 80.h),
                Image.asset('assets/logo/app_logo.png', width: 120.w),
                SizedBox(height: 60.h),
                Text('Log In', style: AppTextStyles.h2.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                )),
                SizedBox(height: 8.h),
                Text('Enter your registered username',
                    style: AppTextStyles.bodyMedium),
                SizedBox(height: 40.h),
                Form(
                  key: _formKey,
                  child: AppTextField(
                    label: '',
                    hint: 'username',
                    controller: _usernameController,
                    validator: Validators.username,
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 24.w,
                          height: 24.w,
                          child: Checkbox(
                            value: _rememberMe,
                            onChanged: (v) =>
                                setState(() => _rememberMe = v ?? false),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text('Remember me',
                            style: AppTextStyles.bodyMedium),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => context.push(RoutePaths.forgotPin),
                      child: Text.rich(
                        TextSpan(
                          text: 'Forgot your ',
                          style: AppTextStyles.bodyMedium,
                          children: [
                            TextSpan(
                              text: 'PIN',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(text: '?'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 28.h),
                GestureDetector(
                  onTap: () => context.push(RoutePaths.signup),
                  child: Text('Sign Up',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      )),
                ),
                SizedBox(height: 28.h),
                AppButton(
                  text: 'Continue',
                  onPressed: _onContinue,
                ),
                SizedBox(height: 40.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3:** Proceed to Task 11 (mpin view) before analyzing — `app_router.dart` still imports `mpin_view.dart`.

---

## Task 11: MPIN view + wire main/app

**Files:**
- Create: `lib/features/auth/presentation/views/mpin_view.dart`
- Create: `lib/app.dart`
- Modify: `lib/main.dart` (full rewrite)

- [ ] **Step 1: `mpin_view.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/app_button.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class MpinView extends StatefulWidget {
  final String username;
  const MpinView({super.key, required this.username});

  @override
  State<MpinView> createState() => _MpinViewState();
}

class _MpinViewState extends State<MpinView> {
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _onLogin() {
    final mpin = _pinController.text.trim();
    if (mpin.length != AppConfig.mpinLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter your ${AppConfig.mpinLength}-digit PIN')),
      );
      return;
    }
    context.read<AuthBloc>().add(
          LoginRequested(username: widget.username, mpin: mpin),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        variant: BackgroundVariant.topCorner,
        child: SafeArea(
          child: BlocListener<AuthBloc, AuthState>(
            listener: (context, state) {
              if (state is AuthError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message)),
                );
              } else if (state is AuthAuthenticated) {
                context.go(RoutePaths.dashboard);
              }
            },
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              child: Column(
                children: [
                  SizedBox(height: 8.h),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left),
                      color: AppColors.primary,
                      onPressed: () => context.pop(),
                    ),
                  ),
                  SizedBox(height: 40.h),
                  Image.asset('assets/logo/app_logo.png', width: 120.w),
                  SizedBox(height: 50.h),
                  Text('Enter MPIN', style: AppTextStyles.h2.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  )),
                  SizedBox(height: 8.h),
                  Text('Enter your PIN', style: AppTextStyles.bodyMedium),
                  SizedBox(height: 32.h),
                  // Username pill with switch-account icon
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 18.w, vertical: 14.h),
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      borderRadius:
                          BorderRadius.circular(AppConfig.borderRadius),
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.username.isEmpty
                                ? 'username'
                                : widget.username,
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: widget.username.isEmpty
                                  ? AppColors.grey400
                                  : AppColors.black,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.go(RoutePaths.login),
                          child: Icon(Icons.swap_horiz,
                              color: AppColors.grey500, size: 22.sp),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 28.h),
                  // 4-box MPIN entry
                  PinCodeTextField(
                    appContext: context,
                    length: AppConfig.mpinLength,
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    obscuringCharacter: '●',
                    animationType: AnimationType.fade,
                    enableActiveFill: true,
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(12),
                      fieldHeight: 56.h,
                      fieldWidth: 56.w,
                      activeFillColor: AppColors.grey50,
                      inactiveFillColor: AppColors.grey50,
                      selectedFillColor: AppColors.grey100,
                      activeColor: AppColors.primary,
                      inactiveColor: AppColors.grey200,
                      selectedColor: AppColors.primary,
                    ),
                    onChanged: (_) {},
                  ),
                  SizedBox(height: 28.h),
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      final loading = state is AuthLoading;
                      return AppButton(
                        text: 'Log in',
                        isLoading: loading,
                        onPressed: loading ? null : _onLogin,
                      );
                    },
                  ),
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: `app.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'config/app_config.dart';
import 'config/routes/app_router.dart';
import 'config/theme/app_theme.dart';
import 'core/network/api_client.dart';
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

class SmartBarangayApp extends StatelessWidget {
  const SmartBarangayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();
    final authRemoteDataSource = AuthRemoteDataSource(apiClient);
    final authRepository = AuthRepositoryImpl(authRemoteDataSource);

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, __) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>(
              create: (_) => AuthBloc(authRepository),
            ),
          ],
          child: MaterialApp.router(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: AppRouter.router,
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 3: `main.dart`** (full rewrite)

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const SmartBarangayApp());
}
```

- [ ] **Step 4: Run** `flutter analyze`. Expected: no errors across the whole project.

- [ ] **Step 5: Commit**

```bash
git add lib/
git commit -m "feat: add splash/login/mpin views, router, and app wiring"
```

---

## Task 12: Update widget test + manual verification

**Files:**
- Modify: `test/widget_test.dart` (the default counter test references the deleted `MyApp` and will fail to compile).

- [ ] **Step 1: Replace `test/widget_test.dart`** with a smoke test:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/app.dart';

void main() {
  testWidgets('App boots to splash without crashing',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBarangayApp());
    await tester.pump();
    expect(find.byType(SmartBarangayApp), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run** `flutter test`. Expected: the smoke test passes (it pumps one frame; no network call fires on splash).

- [ ] **Step 3: Run** `flutter analyze`. Expected: no errors, no warnings.

- [ ] **Step 4: Manual run** `flutter run` on an emulator and verify:
  - Landing shows the STRAT360 logo on a white background with wavy corners, then auto-advances to Login after ~2.5s.
  - Login shows "Log In", username field, Remember me + "Forgot your PIN?" (PIN in orange), Sign Up, orange Continue button.
  - Entering a username and tapping Continue navigates to Enter MPIN with the username shown in the pill.
  - Entering 4 digits and tapping "Log in" shows a loading spinner, then an error snackbar (expected — the API base URL is a placeholder).
  - The back arrow and the swap icon both return to Login.

- [ ] **Step 5: Commit**

```bash
git add test/widget_test.dart
git commit -m "test: replace default counter test with app smoke test"
```

---

## Self-review notes

- **Spec coverage:** every spec section maps to a task — palette/AppConfig (T2), theme (T3), core infra (T4), background (T5), widgets (T6), auth data/domain (T7), bloc (T8), routes incl. stubs (T9), splash+login (T10), mpin+wiring (T11), verification (T12).
- **Type consistency:** `LoginRequested({username, mpin})` defined in T8 is used identically in T11; `AppConfig.mpinLength` defined in T2 used in T4/T8/T11; `BackgroundVariant.{dualCorner,topCorner}` defined in T5 used in T10/T11.
- **Analyze ordering:** Tasks 9–11 intentionally defer `flutter analyze` until all cross-referenced view files exist (router imports views), to avoid spurious missing-import errors mid-task.
