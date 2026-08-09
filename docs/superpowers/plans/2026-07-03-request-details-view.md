# Request Details View Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a "Request Details / Status" screen (matching the Figma "status" design) that a resident reaches by tapping a request card in My Requests, replacing the current "Coming soon" snackbar.

**Architecture:** A single new pure-presentational `StatelessWidget` (`RequestDetailsView`) in the existing `lib/features/my_requests/` module, receiving the already-loaded `RequestSummary` via GoRouter's `extra` parameter — no new cubit, no new datasource, no new backend endpoint. `MyRequestsView`'s card tap is repointed from the coming-soon snackbar to push this new route.

**Tech Stack:** Flutter/Dart, `go_router`, `flutter_screenutil`. Tests: `flutter_test`.

## Global Constraints

- No new backend/API changes — all displayed data (`documentTypeLabel`, `applicationNumber`, `status`, `displayDate`) already exists on the `RequestSummary` entity (`lib/features/my_requests/domain/entities/request_summary.dart`).
- Status Timeline shows exactly 2 rows: "Submitted" (always shown, dated from `request.displayDate`) and one current-status row driven by `request.status.toUpperCase()` — no fabricated intermediate stages (no "Under Review"/"Scheduled"/"In Service" as separate always-shown steps).
- Current-status row copy, by `status.toUpperCase()`:
  - `COMPLETED` → color `AppColors.cardGreenLabel`, label "Completed", description "Your request has been successfully completed."
  - `SCHEDULED` → color `AppColors.cardPeachLabel`, label "Scheduled", description "Your appointment has been confirmed."
  - `REJECTED` → color `AppColors.cardRedLabel`, label "Rejected", description "Your request could not be approved. Please review the requirements and resubmit if needed."
  - anything else (default, covers `PENDING`) → color `AppColors.cardBlueLabel`, label "Pending", description "Your request has been received and is awaiting review."
- Submitted row is always: color `AppColors.cardBlueLabel`, label "Submitted", description "Your request has been received and is awaiting review.", date `request.displayDate`.
- Appointment Details card shows 3 rows (Date, Time, Venue/Location), each value hardcoded to `'—'` (em dash) — no real data.
- Requirements card: hardcoded bullet list `['Valid Government ID', 'Proof of Residency', 'Supporting Documents', 'Photocopies (if required)']` — identical for every request.
- Notes & Instructions card: hardcoded bullet list `['Arrive 15 minutes early.', 'Bring original copies of all documents.', 'Late arrivals may need to be rescheduled.']` — identical for every request.
- No "Need Help?" card anywhere on this screen.
- Match the app's existing design tokens (`AppColors`, `AppTextStyles`, `flutter_screenutil` `.w`/`.h`/`.r` units).

---

### Task 1: `RequestDetailsView`

**Files:**
- Create: `lib/features/my_requests/presentation/views/request_details_view.dart`
- Test: `test/request_details_view_test.dart`

**Interfaces:**
- Consumes: `RequestSummary` (`lib/features/my_requests/domain/entities/request_summary.dart`) — fields `documentType`, `documentTypeLabel`, `applicationNumber`, `status`, `displayDate`.
- Produces: `RequestDetailsView({required RequestSummary request})` (`StatelessWidget`, no other constructor params). Consumed by Task 2's route registration and Task 3's navigation call.

- [ ] **Step 1: Write the failing tests**

Create `test/request_details_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';
import 'package:smart_barangay/features/my_requests/presentation/views/request_details_view.dart';

Widget _harness(RequestSummary request) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: RequestDetailsView(request: request)),
    );

void main() {
  group('RequestDetailsView', () {
    testWidgets(
        'renders header, document type, tracking number, and the Submitted step',
        (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'BC-0009878',
        'document_type': 'CLEARANCE',
        'status': 'PENDING',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('06/09/2026'), findsOneWidget);
    });

    testWidgets('shows Pending as the current status by default', (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'CI-0001',
        'document_type': 'INDIGENCY',
        'status': 'PENDING',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Pending'), findsOneWidget);
      expect(
        find.text('Your request has been received and is awaiting review.'),
        findsNWidgets(2),
      );
    });

    testWidgets('shows Rejected status with the rejection description',
        (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'CR-0002',
        'document_type': 'RESIDENCY',
        'status': 'REJECTED',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Rejected'), findsOneWidget);
      expect(
        find.text(
          'Your request could not be approved. Please review the requirements and resubmit if needed.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows Completed status with the completion description',
        (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'BCT-0003',
        'document_type': 'BARANGAY_CERT',
        'status': 'COMPLETED',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Completed'), findsOneWidget);
      expect(
        find.text('Your request has been successfully completed.'),
        findsOneWidget,
      );
    });

    testWidgets('renders Appointment Details with blank dash values',
        (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'BC-0009878',
        'document_type': 'CLEARANCE',
        'status': 'SCHEDULED',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Appointment Details'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Venue/Location'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(3));
    });

    testWidgets(
        'renders hardcoded Requirements and Notes & Instructions, and no Need Help card',
        (tester) async {
      final request = RequestSummary.fromJson({
        'application_number': 'BC-0009878',
        'document_type': 'CLEARANCE',
        'status': 'PENDING',
        'created_at': '2026-06-09T10:00:00',
      });
      await tester.pumpWidget(_harness(request));

      expect(find.text('Requirements'), findsOneWidget);
      expect(find.text('Valid Government ID'), findsOneWidget);
      expect(find.text('Proof of Residency'), findsOneWidget);
      expect(find.text('Supporting Documents'), findsOneWidget);
      expect(find.text('Photocopies (if required)'), findsOneWidget);

      expect(find.text('Notes & Instructions'), findsOneWidget);
      expect(find.text('Arrive 15 minutes early.'), findsOneWidget);
      expect(
        find.text('Bring original copies of all documents.'),
        findsOneWidget,
      );
      expect(
        find.text('Late arrivals may need to be rescheduled.'),
        findsOneWidget,
      );

      expect(find.text('Need Help?'), findsNothing);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/request_details_view_test.dart`
Expected: FAIL — cannot find `package:smart_barangay/features/my_requests/presentation/views/request_details_view.dart`.

- [ ] **Step 3: Implement the view**

Create `lib/features/my_requests/presentation/views/request_details_view.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/request_summary.dart';

/// Read-only "Status" detail screen for a single request. Receives an
/// already-loaded [RequestSummary] (via GoRouter's `extra`) — no network
/// call, no cubit. See docs/superpowers/specs/2026-07-03-request-details-view-design.md
/// for why the timeline is 2 steps (not Figma's 5 fabricated stages) and why
/// Appointment Details/Requirements/Notes are hardcoded or blank.
class RequestDetailsView extends StatelessWidget {
  final RequestSummary request;

  const RequestDetailsView({super.key, required this.request});

  ({Color bg, Color label, IconData icon}) get _typeStyle =>
      switch (request.documentType.toUpperCase()) {
        'CLEARANCE' => (
            bg: AppColors.cardPeach,
            label: AppColors.cardPeachLabel,
            icon: Icons.badge_outlined,
          ),
        'RESIDENCY' => (
            bg: AppColors.cardBlue,
            label: AppColors.cardBlueLabel,
            icon: Icons.home_outlined,
          ),
        'INDIGENCY' => (
            bg: AppColors.cardPink,
            label: AppColors.cardPinkLabel,
            icon: Icons.volunteer_activism_outlined,
          ),
        'BARANGAY_CERT' => (
            bg: AppColors.cardGreen,
            label: AppColors.cardGreenLabel,
            icon: Icons.description_outlined,
          ),
        _ => (
            bg: AppColors.grey200,
            label: AppColors.grey600,
            icon: Icons.description_outlined,
          ),
      };

  ({Color color, String label, String description}) get _currentStatus =>
      switch (request.status.toUpperCase()) {
        'COMPLETED' => (
            color: AppColors.cardGreenLabel,
            label: 'Completed',
            description: 'Your request has been successfully completed.',
          ),
        'SCHEDULED' => (
            color: AppColors.cardPeachLabel,
            label: 'Scheduled',
            description: 'Your appointment has been confirmed.',
          ),
        'REJECTED' => (
            color: AppColors.cardRedLabel,
            label: 'Rejected',
            description:
                'Your request could not be approved. Please review the requirements and resubmit if needed.',
          ),
        _ => (
            color: AppColors.cardBlueLabel,
            label: 'Pending',
            description:
                'Your request has been received and is awaiting review.',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final type = _typeStyle;
    final currentStatus = _currentStatus;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Icon(Icons.arrow_back_ios_new,
                        size: 20.w, color: AppColors.black),
                  ),
                  SizedBox(width: 8.w),
                  Text('Status', style: AppTextStyles.h4),
                ],
              ),
              SizedBox(height: 24.h),
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 78.w,
                      height: 78.w,
                      decoration: BoxDecoration(
                          color: type.bg, shape: BoxShape.circle),
                      child: Icon(type.icon, size: 36.w, color: type.label),
                    ),
                    SizedBox(height: 13.h),
                    Text(request.documentTypeLabel, style: AppTextStyles.h4),
                    SizedBox(height: 4.h),
                    Text(request.applicationNumber,
                        style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              Text(
                'Status Timeline',
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.black, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 13.h),
              _timelineRow(
                color: AppColors.cardBlueLabel,
                label: 'Submitted',
                description:
                    'Your request has been received and is awaiting review.',
                date: request.displayDate,
                isLast: false,
              ),
              _timelineRow(
                color: currentStatus.color,
                label: currentStatus.label,
                description: currentStatus.description,
                date: null,
                isLast: true,
              ),
              SizedBox(height: 24.h),
              _sectionLabel('Appointment Details'),
              SizedBox(height: 10.h),
              _detailsCard([
                _detailRow('Date', '—'),
                _detailRow('Time', '—'),
                _detailRow('Venue/Location', '—'),
              ]),
              SizedBox(height: 24.h),
              _sectionLabel('Requirements'),
              SizedBox(height: 10.h),
              _bulletCard(const [
                'Valid Government ID',
                'Proof of Residency',
                'Supporting Documents',
                'Photocopies (if required)',
              ]),
              SizedBox(height: 24.h),
              _sectionLabel('Notes & Instructions'),
              SizedBox(height: 10.h),
              _bulletCard(const [
                'Arrive 15 minutes early.',
                'Bring original copies of all documents.',
                'Late arrivals may need to be rescheduled.',
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: AppTextStyles.labelMedium
            .copyWith(color: AppColors.black, fontWeight: FontWeight.w600),
      );

  Widget _timelineRow({
    required Color color,
    required String label,
    required String description,
    required String? date,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 18.w,
                height: 18.w,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(Icons.check, size: 12.w, color: AppColors.white),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 1, color: AppColors.grey300),
                ),
            ],
          ),
          SizedBox(width: 18.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16.h),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: color, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8.h),
                    Text(description,
                        style:
                            AppTextStyles.bodySmall.copyWith(color: AppColors.black)),
                    if (date != null) ...[
                      SizedBox(height: 8.h),
                      Text(date, style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(List<Widget> rows) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(children: rows),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 11.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600)),
          Text(value,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.black, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _bulletCard(List<String> items) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (item) => Padding(
                padding: EdgeInsets.only(bottom: 5.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.grey600)),
                    Expanded(
                      child: Text(item,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.grey600)),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/request_details_view_test.dart`
Expected: All 6 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/my_requests/presentation/views/request_details_view.dart test/request_details_view_test.dart
git commit -m "feat(my_requests): add RequestDetailsView status screen"
```

---

### Task 2: Routing wiring

**Files:**
- Modify: `lib/config/routes/route_paths.dart:28` (add `requestDetails` after `myRequests`)
- Modify: `lib/config/routes/route_names.dart:28` (add `requestDetails` after `myRequests`)
- Modify: `lib/config/routes/app_router.dart:54-56,276-285` (add import + `GoRoute`)

**Interfaces:**
- Consumes: `RequestDetailsView` (Task 1), `RequestSummary` (`lib/features/my_requests/domain/entities/request_summary.dart`).
- Produces: `RoutePaths.requestDetails = '/my-requests/details'`, `RouteNames.requestDetails = 'my-requests-details'`, a registered `GoRoute` reading `state.extra as RequestSummary`. Consumed by Task 3's navigation call.

- [ ] **Step 1: Add the route path constant**

Modify `lib/config/routes/route_paths.dart`, after line 28 (`static const String myRequests = '/my-requests';`), add:

```dart
  static const String requestDetails = '/my-requests/details';
```

- [ ] **Step 2: Add the route name constant**

Modify `lib/config/routes/route_names.dart`, after line 28 (`static const String myRequests = 'my-requests';`), add:

```dart
  static const String requestDetails = 'my-requests-details';
```

- [ ] **Step 3: Import `RequestDetailsView` in the router**

Modify `lib/config/routes/app_router.dart`. Find this existing import block (lines 54-56):

```dart
import '../../features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import '../../features/my_requests/presentation/cubit/my_requests_cubit.dart';
import '../../features/my_requests/presentation/views/my_requests_view.dart';
```

Add, immediately after it:

```dart
import '../../features/my_requests/domain/entities/request_summary.dart';
import '../../features/my_requests/presentation/views/request_details_view.dart';
```

- [ ] **Step 4: Register the `GoRoute`**

Modify `lib/config/routes/app_router.dart`. Find the existing `myRequests` `GoRoute` (lines 276-285):

```dart
      GoRoute(
        path: RoutePaths.myRequests,
        name: RouteNames.myRequests,
        builder: (context, state) => BlocProvider(
          create: (_) => MyRequestsCubit(
            MyRequestsRemoteDataSource(ApiClient()),
          )..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
```

Immediately after it, add:

```dart
      GoRoute(
        path: RoutePaths.requestDetails,
        name: RouteNames.requestDetails,
        builder: (context, state) =>
            RequestDetailsView(request: state.extra as RequestSummary),
      ),
```

- [ ] **Step 5: Verify the app still builds**

Run: `flutter analyze lib/config/routes/app_router.dart`
Expected: `No issues found!`

- [ ] **Step 6: Run the full Flutter test suite**

Run: `flutter test`
Expected: All tests pass (no regressions from the new imports/route).

- [ ] **Step 7: Commit**

```bash
git add lib/config/routes/route_paths.dart lib/config/routes/route_names.dart lib/config/routes/app_router.dart
git commit -m "feat(my_requests): register /my-requests/details route"
```

---

### Task 3: Wire card tap to navigate to Request Details

**Files:**
- Modify: `lib/features/my_requests/presentation/views/my_requests_view.dart:170-179`
- Modify: `test/my_requests_view_test.dart` (update the existing "tapping a request card" test)

**Interfaces:**
- Consumes: `RoutePaths.requestDetails` (Task 2).
- Produces: no new interfaces — changes what `RequestListItem.onTap` does for cards in the list.

- [ ] **Step 1: Update the existing test to expect navigation instead of a snackbar**

In `test/my_requests_view_test.dart`, find the test named `'tapping a request card shows a coming-soon snackbar'`. Its current body looks like:

```dart
    testWidgets('tapping a request card shows a coming-soon snackbar',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.text('BC-0009878'));
      await tester.pump();

      expect(find.text('Coming soon'), findsOneWidget);
    });
```

Replace it with (add the two imports shown at the top if not already present in the file — `go_router` and `RequestDetailsView`):

```dart
    testWidgets('tapping a request card navigates to Request Details',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.text('BC-0009878'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsView), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
    });
```

Add these two imports near the top of `test/my_requests_view_test.dart` (alongside the existing imports):

```dart
import 'package:go_router/go_router.dart';
import 'package:smart_barangay/features/my_requests/presentation/views/request_details_view.dart';
```

The test harness's `MaterialApp(home: BlocProvider(...))` doesn't provide a `GoRouter`, but `context.push()` inside `MyRequestsView`'s card `onTap` requires one. Update the `_harness()` function in the same test file — find:

```dart
Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: BlocProvider(
          create: (_) =>
              MyRequestsCubit(_FakeMyRequestsRemoteDataSource())..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
    );
```

Replace with a `MaterialApp.router` using a minimal in-memory `GoRouter` with two routes (the list screen at `/` and a details screen matching the real `RoutePaths.requestDetails` path):

```dart
Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => BlocProvider(
                create: (_) => MyRequestsCubit(
                  _FakeMyRequestsRemoteDataSource(),
                )..loadRequests(),
                child: const MyRequestsView(),
              ),
            ),
            GoRoute(
              path: RoutePaths.requestDetails,
              builder: (context, state) =>
                  RequestDetailsView(request: state.extra as RequestSummary),
            ),
          ],
        ),
      ),
    );
```

Add these two imports if not already present in the file:

```dart
import 'package:smart_barangay/config/routes/route_paths.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/my_requests_view_test.dart`
Expected: FAIL on `'tapping a request card navigates to Request Details'` — `find.byType(RequestDetailsView)` finds nothing, because `MyRequestsView` still shows the coming-soon snackbar instead of navigating.

- [ ] **Step 3: Wire the card tap to navigate**

Modify `lib/features/my_requests/presentation/views/my_requests_view.dart`. Find (lines 170-179):

```dart
                          else
                            ...state.filteredRequests.map(
                              (r) => Padding(
                                padding: EdgeInsets.only(bottom: 9.h),
                                child: RequestListItem(
                                  request: r,
                                  onTap: () => _comingSoon(context),
                                ),
                              ),
                            ),
```

Change the inner `onTap` to:

```dart
                          else
                            ...state.filteredRequests.map(
                              (r) => Padding(
                                padding: EdgeInsets.only(bottom: 9.h),
                                child: RequestListItem(
                                  request: r,
                                  onTap: () => context.push(
                                    RoutePaths.requestDetails,
                                    extra: r,
                                  ),
                                ),
                              ),
                            ),
```

The filter (tune) button's `onTap: () => _comingSoon(context)` a few lines above stays unchanged — only the `RequestListItem`'s `onTap` changes.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/my_requests_view_test.dart`
Expected: All tests in this file pass.

- [ ] **Step 5: Run the full Flutter test suite**

Run: `flutter test`
Expected: Same pass/fail counts as before this task except this file's tests, i.e. no new failures beyond the 2 pre-existing unrelated ones already present in `widget_test.dart`.

- [ ] **Step 6: Commit**

```bash
git add lib/features/my_requests/presentation/views/my_requests_view.dart test/my_requests_view_test.dart
git commit -m "feat(my_requests): navigate to Request Details when a card is tapped"
```
