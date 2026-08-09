# About Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a static "About" screen (app logo, name, version, description, feature list) and wire the existing drawer "About" tile to navigate to it instead of the Coming Soon placeholder.

**Architecture:** A single view (`AboutView`) following the existing `ProfileView` pattern exactly — `ProfileHeader` + `AppDrawer` endDrawer fed by a `BlocBuilder<ProfileCubit, ProfileState>` (so the drawer's "Hi, {name}!" greeting is real, not blank) + scrollable static body — with one small piece of local state to hold the async-loaded `PackageInfo`. The `ProfileCubit` is provided by the route (same `ProfileCubit(ProfileRemoteDataSource(ApiClient()))..loadProfile()` used by the `profile` route), reusing existing infrastructure rather than inventing a new one. No new cubit/bloc, no new network calls. A new route is registered in the existing `GoRouter` config, and the drawer's About tile is repointed to it.

**Tech Stack:** Flutter, `go_router` (routing), `flutter_bloc` (reusing `ProfileCubit` for the drawer greeting), `package_info_plus` (already a dependency — reads app version/build number), `flutter_screenutil` (sizing), `flutter_animate` (entrance fade, matching `ProfileView`), `flutter_test` (widget tests).

## Global Constraints

- Use `AppColors`, `AppTextStyles`, and `.w`/`.h` (ScreenUtil) sizing exactly as done in `lib/features/profile/presentation/views/profile_view.dart` — do not introduce new color or text-style constants.
- App name shown on screen: `"Smart Barangay 360"` (matches `pubspec.yaml` description).
- Version line format: `v${info.version} (${info.buildNumber})`.
- Footer copy: `"© 2026 Smart Barangay 360"`.
- Feature list items (in this exact order): `Apply for Barangay Clearance`, `Apply for Certificate of Residency`, `Apply for Certificate of Indigency`, `Apply for Barangay Certification`, `Apply for Barangay ID`, `Track your requests`.
- Description paragraph (exact copy): `"Smart Barangay 360 brings barangay document requests online — apply for certificates, clearances, and IDs, and track every request from your phone."`

---

### Task 1: Create `AboutView` with version loading and widget test

**Files:**
- Create: `lib/features/about/presentation/views/about_view.dart`
- Create: `test/about_view_test.dart`

**Interfaces:**
- Consumes: `AppColors`, `AppTextStyles` (`lib/config/theme/`), `AppAssets.appLogo` (`lib/core/utils/app_assets.dart`), `ProfileHeader` (`lib/features/profile/presentation/widgets/profile_header.dart`), `ProfileSectionHeader` (`lib/features/profile/presentation/widgets/profile_section_header.dart`), `AppDrawer` (`lib/core/widgets/app_drawer.dart`), `RoutePaths.about` (`lib/config/routes/route_paths.dart`, added in Task 2), `ProfileCubit` / `ProfileState` (`lib/features/profile/presentation/cubit/`, existing — expects a `ProfileCubit` ancestor provided by whoever builds `AboutView`), `PackageInfo.fromPlatform()` (`package_info_plus`).
- Produces: `class AboutView extends StatefulWidget` with a no-arg `const AboutView({super.key})` constructor — this is what Task 2's route builder instantiates (wrapped in a `BlocProvider<ProfileCubit>`, same as the existing `profile` route).

- [ ] **Step 1: Write the failing widget test**

```dart
// test/about_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smart_barangay/features/about/presentation/views/about_view.dart';
import 'package:smart_barangay/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:smart_barangay/features/profile/presentation/cubit/profile_cubit.dart';

/// Stand-in for the backend `get_user` call so tests run without a network.
/// Implements the public interface only (the ApiClient field is
/// library-private, so it isn't part of the contract).
class _FakeProfileRemoteDataSource implements ProfileRemoteDataSource {
  @override
  Future<Map<String, dynamic>> getProfile() async => {
        'status': true,
        'first_name': 'Henry',
      };

  @override
  Future<Map<String, dynamic>> requestProfileUpdate({
    required List<Map<String, String>> updates,
  }) async =>
      {'status': true};

  @override
  Future<Map<String, dynamic>> getProfileUpdateRequests() async =>
      {'status': true, 'data': []};
}

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: BlocProvider(
          create: (_) =>
              ProfileCubit(_FakeProfileRemoteDataSource())..loadProfile(),
          child: const AboutView(),
        ),
      ),
    );

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Smart Barangay 360',
      packageName: 'com.example.smart_barangay',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  group('AboutView', () {
    testWidgets('renders header, name, version, description, and features',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(find.text('Smart Barangay 360'), findsWidgets);
      expect(find.text('v1.0.0 (1)'), findsOneWidget);
      expect(
        find.text(
          'Smart Barangay 360 brings barangay document requests online — '
          'apply for certificates, clearances, and IDs, and track every '
          'request from your phone.',
        ),
        findsOneWidget,
      );
      expect(find.text('What you can do'), findsOneWidget);
      expect(find.text('Apply for Barangay Clearance'), findsOneWidget);
      expect(find.text('Apply for Certificate of Residency'), findsOneWidget);
      expect(find.text('Apply for Certificate of Indigency'), findsOneWidget);
      expect(find.text('Apply for Barangay Certification'), findsOneWidget);
      expect(find.text('Apply for Barangay ID'), findsOneWidget);
      expect(find.text('Track your requests'), findsOneWidget);
      expect(find.text('© 2026 Smart Barangay 360'), findsOneWidget);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/about_view_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:smart_barangay/features/about/presentation/views/about_view.dart'` (file not created yet).

- [ ] **Step 3: Write the implementation**

```dart
// lib/features/about/presentation/views/about_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../profile/presentation/cubit/profile_state.dart';
import '../../../profile/presentation/widgets/profile_header.dart';
import '../../../profile/presentation/widgets/profile_section_header.dart';

class AboutView extends StatefulWidget {
  const AboutView({super.key});

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  static const List<String> _features = [
    'Apply for Barangay Clearance',
    'Apply for Certificate of Residency',
    'Apply for Certificate of Indigency',
    'Apply for Barangay Certification',
    'Apply for Barangay ID',
    'Track your requests',
  ];

  String? _versionLine;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _versionLine = 'v${info.version} (${info.buildNumber})';
      });
    } catch (_) {
      // Local device metadata only — omit the version line on failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      endDrawer: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) => AppDrawer(
          userName: state.profile.firstName,
          currentRoute: RoutePaths.about,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHeader(
                title: 'About',
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.push('/dashboard'),
                onMenuTap: () => Scaffold.of(context).openEndDrawer(),
              ),
              SizedBox(height: 24.h),
              _content(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _logo(),
        SizedBox(height: 16.h),
        Center(
          child: Text(
            'Smart Barangay 360',
            style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (_versionLine != null) ...[
          SizedBox(height: 4.h),
          Center(
            child: Text(
              _versionLine!,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey600),
            ),
          ),
        ],
        SizedBox(height: 20.h),
        Text(
          'Smart Barangay 360 brings barangay document requests online — '
          'apply for certificates, clearances, and IDs, and track every '
          'request from your phone.',
          style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
        ),
        SizedBox(height: 24.h),
        const ProfileSectionHeader(
          icon: Icons.checklist_outlined,
          title: 'What you can do',
        ),
        SizedBox(height: 16.h),
        ..._features.map(_featureRow),
        SizedBox(height: 24.h),
        Center(
          child: Text(
            '© 2026 Smart Barangay 360',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey400),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 350.ms).slideY(
          begin: 0.04,
          end: 0,
          duration: 350.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _logo() {
    return Center(
      child: Container(
        width: 96.w,
        height: 96.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.grey100,
          border: Border.all(color: AppColors.grey200, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(AppAssets.appLogo, fit: BoxFit.cover),
      ),
    );
  }

  Widget _featureRow(String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 20.w, color: AppColors.accent),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(label, style: AppTextStyles.bodyMedium),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/about_view_test.dart`
Expected: PASS (all `expect` assertions succeed)

- [ ] **Step 5: Commit**

```bash
git add lib/features/about/presentation/views/about_view.dart test/about_view_test.dart
git commit -m "feat: add About view with app info and feature list"
```

---

### Task 2: Register the `/about` route

**Files:**
- Modify: `lib/config/routes/route_paths.dart`
- Modify: `lib/config/routes/route_names.dart`
- Modify: `lib/config/routes/app_router.dart`

**Interfaces:**
- Consumes: `AboutView` (from Task 1, `lib/features/about/presentation/views/about_view.dart`), `ProfileCubit` + `ProfileRemoteDataSource` + `ApiClient` (existing, already imported by `app_router.dart` for the `profile` route).
- Produces: `RoutePaths.about` (`String`, value `'/about'`) and `RouteNames.about` (`String`, value `'about'`) — consumed by Task 3's drawer navigation.

- [ ] **Step 1: Add the path constant**

In `lib/config/routes/route_paths.dart`, add after the `profile`-related entries (near line 18, after `deleteAccount`):

```dart
  static const String about = '/about';
```

- [ ] **Step 2: Add the route name constant**

In `lib/config/routes/route_names.dart`, add after `deleteAccount` (near line 18):

```dart
  static const String about = 'about';
```

- [ ] **Step 3: Register the route and import**

In `lib/config/routes/app_router.dart`, add the import near the other feature imports (after the `profile` imports, around line 28):

```dart
import '../../features/about/presentation/views/about_view.dart';
```

Then add a new `GoRoute` entry right after the `deleteAccount` route block (after the block ending around line 292, before the `kyc` route). This mirrors the existing `profile` route's `BlocProvider<ProfileCubit>` wiring exactly, so the drawer's greeting is populated the same way:

```dart
      GoRoute(
        path: RoutePaths.about,
        name: RouteNames.about,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ProfileCubit(ProfileRemoteDataSource(ApiClient()))..loadProfile(),
          child: const AboutView(),
        ),
      ),
```

- [ ] **Step 4: Verify the project still analyzes cleanly**

Run: `flutter analyze lib/config/routes`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/config/routes/route_paths.dart lib/config/routes/route_names.dart lib/config/routes/app_router.dart
git commit -m "feat: register /about route"
```

---

### Task 3: Wire the drawer's About tile to the new route

**Files:**
- Modify: `lib/core/widgets/app_drawer.dart`

**Interfaces:**
- Consumes: `RoutePaths.about` (from Task 2).
- Produces: none (leaf change — nothing downstream depends on this task).

- [ ] **Step 1: Add a `_goToAbout` navigation method**

In `lib/core/widgets/app_drawer.dart`, add this method right after `_goToDeleteAccount` (after line 108):

```dart
  void _goToAbout(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.about) {
      context.push(RoutePaths.about);
    }
  }
```

- [ ] **Step 2: Replace the About tile's `onTap` and add active-state**

Replace this block (around lines 149-154):

```dart
            _tile(
              context,
              icon: Icons.info_outline,
              label: 'About',
              onTap: () => _openComingSoon(context, 'About'),
            ),
```

with:

```dart
            _tile(
              context,
              icon: Icons.info_outline,
              label: 'About',
              active: currentRoute == RoutePaths.about,
              onTap: () => _goToAbout(context),
            ),
```

- [ ] **Step 3: Verify the project analyzes cleanly**

Run: `flutter analyze lib/core/widgets/app_drawer.dart`
Expected: `No issues found!`

- [ ] **Step 4: Manual smoke test**

Run: `flutter run` (on an emulator/device), log in, open the drawer from Dashboard, tap "About".
Expected: The About screen opens showing logo, name, version, description, feature list, and footer; the drawer's own "About" tile is now highlighted (active state) when reopened from the About screen; back button returns to Dashboard.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_drawer.dart
git commit -m "feat: wire drawer About tile to the About screen"
```

---

## Self-Review Notes

- **Spec coverage:** logo/name/version/description → Task 1; feature list → Task 1; footer → Task 1; route → Task 2; drawer wiring + active state → Task 3. All spec items covered.
- **No placeholders:** every step has literal code/commands; no "TBD" or "similar to Task N" references.
- **Type consistency:** `AboutView` is a no-arg `StatefulWidget` in both Task 1 (definition) and Task 2 (route builder use). `RoutePaths.about` / `RouteNames.about` are `String` constants used identically in Tasks 2 and 3.
- **Correctness fix during self-review:** the original draft passed `userName: ''` directly to `AppDrawer`, which would render a blank "Hi, !" greeting. Revised to reuse the existing `ProfileCubit` (same pattern as the `profile` route) so the greeting is populated from the real profile, consistent with how every other authenticated screen in the app builds its drawer.
