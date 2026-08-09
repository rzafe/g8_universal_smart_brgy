# Privacy Policy & Terms and Conditions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a shared static-legal-content screen component, two wrapper screens (Privacy Policy, Terms and Conditions) built on it, register their routes, and add both to the drawer's Settings section.

**Architecture:** A single reusable `LegalDocumentView` (title + list of `LegalSection`) renders the shared shell — no drawer/menu, back button via `ProfileHeader(showMenu: false)`, scrollable body — exactly like the post-menu-removal `AboutView`. `PrivacyPolicyView` and `TermsConditionsView` are thin wrappers that each own a `static const List<LegalSection>` content constant and hand it to `LegalDocumentView`. Both routes are fully static (no cubit/bloc, no `BlocProvider`, no network calls). Two new drawer tiles route to them.

**Tech Stack:** Flutter, `go_router` (routing), `flutter_screenutil` (sizing), `flutter_test` (widget tests).

## Global Constraints

- Use `AppColors`, `AppTextStyles`, and `.w`/`.h` (ScreenUtil) sizing exactly as done in `lib/features/about/presentation/views/about_view.dart` — do not introduce new color or text-style constants.
- `LegalDocumentView` takes no `Scaffold`-level menu/drawer — pass `showMenu: false` to `ProfileHeader`, matching `AboutView`'s current (post menu-removal) pattern.
- Route paths: `RoutePaths.privacyPolicy = '/privacy-policy'`, `RoutePaths.termsConditions = '/terms-conditions'`. Route names: `RouteNames.privacyPolicy = 'privacy-policy'`, `RouteNames.termsConditions = 'terms-conditions'`.
- Both routes registered as plain `builder: (context, state) => const XView()` — no `BlocProvider` wrapping (there is no cubit dependency for either screen).
- Drawer tiles: "Privacy Policy" (`Icons.privacy_tip_outlined`) and "Terms and Conditions" (`Icons.gavel_outlined` — `Icons.description_outlined` is already used by the "My Requests" tile, so it is not reused here), both added to the **Settings** section after "Change Password" and before "Log Out".

---

### Task 1: Create `LegalDocumentView` with widget test

**Files:**
- Create: `lib/core/widgets/legal_document_view.dart`
- Create: `test/legal_document_view_test.dart`

**Interfaces:**
- Consumes: `AppColors`, `AppTextStyles` (`lib/config/theme/`), `ProfileHeader` (`lib/features/profile/presentation/widgets/profile_header.dart`, already supports `showMenu: false` from the About-view menu-removal change).
- Produces: `class LegalSection` with `final String heading; final String body; const LegalSection({required this.heading, required this.body});` and `class LegalDocumentView extends StatelessWidget` with constructor `const LegalDocumentView({super.key, required this.title, required this.sections})` where `title` is `String` and `sections` is `List<LegalSection>` — these exact names and types are what Task 2's wrapper views instantiate.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/legal_document_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/core/widgets/legal_document_view.dart';

Widget _harness(String title, List<LegalSection> sections) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: LegalDocumentView(title: title, sections: sections),
      ),
    );

void main() {
  group('LegalDocumentView', () {
    testWidgets('renders the title and every section heading and body',
        (tester) async {
      const sections = [
        LegalSection(heading: 'Introduction', body: 'This is the intro body.'),
        LegalSection(heading: 'Contact Us', body: 'Contact the office.'),
      ];
      await tester.pumpWidget(_harness('Test Document', sections));

      expect(find.text('Test Document'), findsOneWidget);
      expect(find.text('Introduction'), findsOneWidget);
      expect(find.text('This is the intro body.'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
      expect(find.text('Contact the office.'), findsOneWidget);
    });

    testWidgets('renders sections in the given order', (tester) async {
      const sections = [
        LegalSection(heading: 'First', body: 'First body.'),
        LegalSection(heading: 'Second', body: 'Second body.'),
      ];
      await tester.pumpWidget(_harness('Ordered Document', sections));

      final firstIndex = tester.getTopLeft(find.text('First')).dy;
      final secondIndex = tester.getTopLeft(find.text('Second')).dy;
      expect(firstIndex, lessThan(secondIndex));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/legal_document_view_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:smart_barangay/core/widgets/legal_document_view.dart'` (file not created yet).

- [ ] **Step 3: Write the implementation**

```dart
// lib/core/widgets/legal_document_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../../features/profile/presentation/widgets/profile_header.dart';

class LegalSection {
  final String heading;
  final String body;

  const LegalSection({required this.heading, required this.body});
}

class LegalDocumentView extends StatelessWidget {
  final String title;
  final List<LegalSection> sections;

  const LegalDocumentView({
    super.key,
    required this.title,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHeader(
                title: title,
                showMenu: false,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.push('/dashboard'),
              ),
              SizedBox(height: 24.h),
              ...sections.map(_section),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(LegalSection section) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.heading,
            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 8.h),
          Text(
            section.body,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/legal_document_view_test.dart`
Expected: PASS (both tests)

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/legal_document_view.dart test/legal_document_view_test.dart
git commit -m "feat: add shared LegalDocumentView for static legal content screens"
```

---

### Task 2: Create `PrivacyPolicyView` and `TermsConditionsView` with content and tests

**Files:**
- Create: `lib/features/legal/presentation/views/privacy_policy_view.dart`
- Create: `lib/features/legal/presentation/views/terms_conditions_view.dart`
- Create: `test/privacy_policy_view_test.dart`
- Create: `test/terms_conditions_view_test.dart`

**Interfaces:**
- Consumes: `LegalDocumentView`, `LegalSection` (from Task 1, `lib/core/widgets/legal_document_view.dart`).
- Produces: `class PrivacyPolicyView extends StatelessWidget` and `class TermsConditionsView extends StatelessWidget`, both no-arg `const` constructors (`const PrivacyPolicyView({super.key})` / `const TermsConditionsView({super.key})`) — these are what Task 3's route builders instantiate.

- [ ] **Step 1: Write the failing tests**

```dart
// test/privacy_policy_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/legal/presentation/views/privacy_policy_view.dart';

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => const MaterialApp(home: PrivacyPolicyView()),
    );

void main() {
  group('PrivacyPolicyView', () {
    testWidgets('renders the title and all ten section headings',
        (tester) async {
      await tester.pumpWidget(_harness());

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Introduction'), findsOneWidget);
      expect(find.text('Information We Collect'), findsOneWidget);
      expect(find.text('How We Use Your Information'), findsOneWidget);
      expect(find.text('Data Sharing and Disclosure'), findsOneWidget);
      expect(find.text('Data Security'), findsOneWidget);
      expect(find.text('Data Retention'), findsOneWidget);
      expect(find.text('Your Rights'), findsOneWidget);
      expect(find.text("Children's Privacy"), findsOneWidget);
      expect(find.text('Changes to This Policy'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
    });
  });
}
```

```dart
// test/terms_conditions_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/legal/presentation/views/terms_conditions_view.dart';

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => const MaterialApp(home: TermsConditionsView()),
    );

void main() {
  group('TermsConditionsView', () {
    testWidgets('renders the title and all twelve section headings',
        (tester) async {
      await tester.pumpWidget(_harness());

      expect(find.text('Terms and Conditions'), findsOneWidget);
      expect(find.text('Acceptance of Terms'), findsOneWidget);
      expect(find.text('Eligibility'), findsOneWidget);
      expect(find.text('Description of Service'), findsOneWidget);
      expect(find.text('User Accounts and Responsibilities'), findsOneWidget);
      expect(find.text('Acceptable Use'), findsOneWidget);
      expect(find.text('Document Requests and Processing'), findsOneWidget);
      expect(find.text('Service Availability'), findsOneWidget);
      expect(find.text('Limitation of Liability'), findsOneWidget);
      expect(find.text('Termination'), findsOneWidget);
      expect(find.text('Governing Law'), findsOneWidget);
      expect(find.text('Changes to These Terms'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/privacy_policy_view_test.dart test/terms_conditions_view_test.dart`
Expected: FAIL — both files reference views that don't exist yet (`Target of URI doesn't exist`).

- [ ] **Step 3: Write the implementations**

```dart
// lib/features/legal/presentation/views/privacy_policy_view.dart
import 'package:flutter/material.dart';
import '../../../../core/widgets/legal_document_view.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      heading: 'Introduction',
      body:
          'This Privacy Policy explains how Smart Barangay 360 collects, uses, '
          'and protects the personal information of residents who use this '
          'app to request barangay documents and services. By using the app, '
          'you agree to the practices described here.',
    ),
    LegalSection(
      heading: 'Information We Collect',
      body:
          'We collect personal details such as your name, sex, phone number, '
          'email address, and residential address. During identity '
          'verification (KYC), we may also collect a photo of a valid '
          'government ID and a selfie. When you apply for a certificate, '
          'clearance, or barangay ID, we collect the request details you '
          'submit.',
    ),
    LegalSection(
      heading: 'How We Use Your Information',
      body:
          'Your information is used to verify your identity, process your '
          'document requests, communicate updates on the status of your '
          'requests, and improve the services offered through this app.',
    ),
    LegalSection(
      heading: 'Data Sharing and Disclosure',
      body:
          'Your information is shared only with authorized barangay office '
          'staff who process your requests. We do not sell your data to '
          'third parties. We may disclose information when required to do '
          'so by law.',
    ),
    LegalSection(
      heading: 'Data Security',
      body:
          'We use encrypted connections to transmit your data and store it '
          'securely. Access to your information is limited to barangay '
          'personnel who need it to perform their duties.',
    ),
    LegalSection(
      heading: 'Data Retention',
      body:
          'We retain your information only for as long as necessary to '
          'provide our services and to comply with legal record-keeping '
          'requirements set by the barangay and local government.',
    ),
    LegalSection(
      heading: 'Your Rights',
      body:
          'You may request to view, correct, or delete your personal '
          'information by visiting or contacting your barangay office '
          'directly.',
    ),
    LegalSection(
      heading: "Children's Privacy",
      body:
          'Smart Barangay 360 is intended for residents who are eligible to '
          'hold barangay-issued documents and is not directed at young '
          'children.',
    ),
    LegalSection(
      heading: 'Changes to This Policy',
      body:
          'We may update this Privacy Policy from time to time. Continued '
          'use of the app after changes are posted means you accept the '
          'updated policy.',
    ),
    LegalSection(
      heading: 'Contact Us',
      body:
          'If you have questions about this Privacy Policy, please contact '
          'your barangay office.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Privacy Policy',
      sections: _sections,
    );
  }
}
```

```dart
// lib/features/legal/presentation/views/terms_conditions_view.dart
import 'package:flutter/material.dart';
import '../../../../core/widgets/legal_document_view.dart';

class TermsConditionsView extends StatelessWidget {
  const TermsConditionsView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      heading: 'Acceptance of Terms',
      body:
          'By downloading, accessing, or using Smart Barangay 360, you agree '
          'to be bound by these Terms and Conditions. If you do not agree, '
          'please do not use the app.',
    ),
    LegalSection(
      heading: 'Eligibility',
      body:
          'You must be a registered resident of the barangay to use the '
          'document request services offered through this app.',
    ),
    LegalSection(
      heading: 'Description of Service',
      body:
          'Smart Barangay 360 allows residents to apply for barangay '
          'documents such as clearances, certificates, and IDs, and to track '
          'the status of their requests online.',
    ),
    LegalSection(
      heading: 'User Accounts and Responsibilities',
      body:
          'You are responsible for providing accurate information when '
          'using the app and for keeping your MPIN and account credentials '
          'confidential.',
    ),
    LegalSection(
      heading: 'Acceptable Use',
      body:
          'You agree not to submit false information, impersonate another '
          'resident, or misuse the app in any way that could harm the '
          'barangay or other users.',
    ),
    LegalSection(
      heading: 'Document Requests and Processing',
      body:
          'All requests submitted through the app are reviewed and '
          'processed by barangay staff. Approval is not guaranteed and '
          'depends on your eligibility and the documents you provide.',
    ),
    LegalSection(
      heading: 'Service Availability',
      body:
          "The app may occasionally be unavailable due to maintenance or "
          "circumstances outside the barangay's control. We will try to "
          "minimize any disruption.",
    ),
    LegalSection(
      heading: 'Limitation of Liability',
      body:
          'The barangay is not liable for delays or issues caused by '
          'inaccurate information you submit or by events beyond its '
          'reasonable control.',
    ),
    LegalSection(
      heading: 'Termination',
      body:
          'Access to the app may be suspended or terminated if you violate '
          'these Terms or use the service fraudulently.',
    ),
    LegalSection(
      heading: 'Governing Law',
      body:
          'These Terms are governed by the laws of the Republic of the '
          'Philippines and applicable local barangay ordinances.',
    ),
    LegalSection(
      heading: 'Changes to These Terms',
      body:
          'These Terms may be updated from time to time. Continued use of '
          'the app after changes are posted means you accept the updated '
          'Terms.',
    ),
    LegalSection(
      heading: 'Contact Us',
      body:
          'If you have questions about these Terms and Conditions, please '
          'contact your barangay office.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Terms and Conditions',
      sections: _sections,
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/privacy_policy_view_test.dart test/terms_conditions_view_test.dart`
Expected: PASS (both files)

- [ ] **Step 5: Commit**

```bash
git add lib/features/legal/presentation/views/privacy_policy_view.dart lib/features/legal/presentation/views/terms_conditions_view.dart test/privacy_policy_view_test.dart test/terms_conditions_view_test.dart
git commit -m "feat: add Privacy Policy and Terms and Conditions content screens"
```

---

### Task 3: Register the `/privacy-policy` and `/terms-conditions` routes

**Files:**
- Modify: `lib/config/routes/route_paths.dart`
- Modify: `lib/config/routes/route_names.dart`
- Modify: `lib/config/routes/app_router.dart`

**Interfaces:**
- Consumes: `PrivacyPolicyView`, `TermsConditionsView` (from Task 2).
- Produces: `RoutePaths.privacyPolicy` (`String`, `'/privacy-policy'`), `RoutePaths.termsConditions` (`String`, `'/terms-conditions'`), `RouteNames.privacyPolicy` (`String`, `'privacy-policy'`), `RouteNames.termsConditions` (`String`, `'terms-conditions'`) — consumed by Task 4's drawer navigation.

- [ ] **Step 1: Add the path constants**

In `lib/config/routes/route_paths.dart`, add after the `about` entry:

```dart
  static const String privacyPolicy = '/privacy-policy';
  static const String termsConditions = '/terms-conditions';
```

- [ ] **Step 2: Add the route name constants**

In `lib/config/routes/route_names.dart`, add after the `about` entry:

```dart
  static const String privacyPolicy = 'privacy-policy';
  static const String termsConditions = 'terms-conditions';
```

- [ ] **Step 3: Register the routes and imports**

In `lib/config/routes/app_router.dart`, add the imports near the `about_view.dart` import:

```dart
import '../../features/legal/presentation/views/privacy_policy_view.dart';
import '../../features/legal/presentation/views/terms_conditions_view.dart';
```

Then add two new `GoRoute` entries right after the `about` route block:

```dart
      GoRoute(
        path: RoutePaths.privacyPolicy,
        name: RouteNames.privacyPolicy,
        builder: (context, state) => const PrivacyPolicyView(),
      ),
      GoRoute(
        path: RoutePaths.termsConditions,
        name: RouteNames.termsConditions,
        builder: (context, state) => const TermsConditionsView(),
      ),
```

- [ ] **Step 4: Verify the project still analyzes cleanly**

Run: `flutter analyze lib/config/routes`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/config/routes/route_paths.dart lib/config/routes/route_names.dart lib/config/routes/app_router.dart
git commit -m "feat: register /privacy-policy and /terms-conditions routes"
```

---

### Task 4: Wire drawer Settings tiles for both documents

**Files:**
- Modify: `lib/core/widgets/app_drawer.dart`

**Interfaces:**
- Consumes: `RoutePaths.privacyPolicy`, `RoutePaths.termsConditions` (from Task 3).
- Produces: none (leaf change — nothing downstream depends on this task).

- [ ] **Step 1: Add `_goToPrivacyPolicy` and `_goToTerms` navigation methods**

In `lib/core/widgets/app_drawer.dart`, add these methods right after `_goToAbout`:

```dart
  void _goToPrivacyPolicy(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.privacyPolicy) {
      context.push(RoutePaths.privacyPolicy);
    }
  }

  void _goToTerms(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.termsConditions) {
      context.push(RoutePaths.termsConditions);
    }
  }
```

- [ ] **Step 2: Add the two tiles to the Settings section**

Replace this block (the Settings section's "Change Password" tile followed directly by the commented-out "Report Issue" tile):

```dart
            _tile(
              context,
              icon: Icons.lock_outline,
              label: 'Change Password',
              onTap: () => _startChangePin(context),
            ),
            // _tile(
            //   context,
            //   icon: Icons.report_problem_outlined,
            //   label: 'Report Issue',
            //   onTap: () => _openComingSoon(context, 'Report Issue'),
            // ),
```

with:

```dart
            _tile(
              context,
              icon: Icons.lock_outline,
              label: 'Change Password',
              onTap: () => _startChangePin(context),
            ),
            _tile(
              context,
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy Policy',
              active: currentRoute == RoutePaths.privacyPolicy,
              onTap: () => _goToPrivacyPolicy(context),
            ),
            _tile(
              context,
              icon: Icons.gavel_outlined,
              label: 'Terms and Conditions',
              active: currentRoute == RoutePaths.termsConditions,
              onTap: () => _goToTerms(context),
            ),
            // _tile(
            //   context,
            //   icon: Icons.report_problem_outlined,
            //   label: 'Report Issue',
            //   onTap: () => _openComingSoon(context, 'Report Issue'),
            // ),
```

- [ ] **Step 3: Verify the project analyzes cleanly**

Run: `flutter analyze lib/core/widgets/app_drawer.dart`
Expected: `No issues found!`

- [ ] **Step 4: Manual smoke test**

Run: `flutter run` (on an emulator/device), log in, open the drawer from Dashboard, scroll to Settings, tap "Privacy Policy".
Expected: The Privacy Policy screen opens showing all ten sections; back button returns to Dashboard. Repeat for "Terms and Conditions", confirming all twelve sections render and back navigation works.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_drawer.dart
git commit -m "feat: wire drawer Settings tiles to Privacy Policy and Terms screens"
```

---

## Self-Review Notes

- **Spec coverage:** shared `LegalDocumentView` → Task 1; both documents' full content (10 + 12 sections) → Task 2; routes → Task 3; drawer wiring in Settings section → Task 4. All spec items covered.
- **No placeholders:** every step has literal code/commands; all 22 section bodies are fully written out, not summarized.
- **Type consistency:** `LegalSection(heading, body)` and `LegalDocumentView(title, sections)` are defined in Task 1 and consumed identically (same field/param names) in Task 2. `RoutePaths.privacyPolicy` / `RoutePaths.termsConditions` are `String` constants used identically in Tasks 3 and 4. `PrivacyPolicyView` / `TermsConditionsView` are no-arg `StatelessWidget`s in both Task 2 (definition) and Task 3 (route builder use).
- **Icon collision check:** confirmed `Icons.gavel_outlined` is not already used elsewhere in `app_drawer.dart` (existing icons: `home_outlined`, `notifications_outlined`, `description_outlined`, `person_outline`, `info_outline`, `manage_accounts_outlined`, `lock_outline`, `logout`, `delete_outline`); `Icons.privacy_tip_outlined` is likewise unused elsewhere in the file.
