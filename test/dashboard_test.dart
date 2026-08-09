import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/dashboard/data/datasources/dashboard_remote_datasource.dart';
import 'package:smart_barangay/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:smart_barangay/features/dashboard/presentation/cubit/dashboard_state.dart';
import 'package:smart_barangay/features/dashboard/presentation/views/dashboard_view.dart';

/// Stand-in for the backend `get_user` call so tests run without a network or
/// secure storage. Implements the public interface only (the ApiClient field is
/// library-private, so it isn't part of the contract).
class _FakeDashboardRemoteDataSource implements DashboardRemoteDataSource {
  final String userStatus;
  final bool isVerified;

  _FakeDashboardRemoteDataSource({
    this.userStatus = 'NOT_VERIFIED',
    this.isVerified = false,
  });

  @override
  Future<Map<String, dynamic>> getUser() async => {
        'status': true,
        'user_name': 'Henry',
        'is_verified': isVerified,
        'user_status': userStatus,
      };
}

void main() {
  DashboardCubit makeCubit({
    String userStatus = 'NOT_VERIFIED',
    bool isVerified = false,
  }) =>
      DashboardCubit(_FakeDashboardRemoteDataSource(
        userStatus: userStatus,
        isVerified: isVerified,
      ));

  group('DashboardCubit', () {
    test('loadDashboard emits loaded state with the fetched name', () async {
      final cubit = makeCubit();
      await cubit.loadDashboard();
      final state = cubit.state;

      expect(state.status, DashboardStatus.loaded);
      expect(state.userName, 'Henry');
      expect(state.documents.length, 4);
      expect(state.isVerified, isFalse);

      await cubit.close();
    });
  });

  group('DashboardView', () {
    Widget harness({
      String userStatus = 'NOT_VERIFIED',
      bool isVerified = false,
    }) {
      return ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, child) => MaterialApp(
          home: BlocProvider(
            create: (_) => makeCubit(
              userStatus: userStatus,
              isVerified: isVerified,
            )..loadDashboard(),
            child: const DashboardView(),
          ),
        ),
      );
    }

    testWidgets('renders greeting, document cards and verify banner',
        (tester) async {
      await tester.pumpWidget(harness());
      // Let the async load + flutter_animate entrance settle (no timer leaks).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('Henry'), findsOneWidget);
      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('Certificate of Residency'), findsOneWidget);
      expect(find.text('Certificate of Indigency'), findsOneWidget);
      expect(find.text('Barangay Certification'), findsOneWidget);
      expect(find.text("You're Almost Ready!"), findsOneWidget);
      expect(find.text('Apply for Barangay ID'), findsOneWidget);
    });

    testWidgets(
        'unverified resident is blocked by identity check before requesting a '
        'document', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Barangay Clearance'));
      await tester.pumpAndSettle();

      // The identity gate fires instead of navigating to the request screen.
      // ('Verify Now' also appears on the dashboard banner, so the dialog title
      // is the unambiguous proof the gate opened.)
      expect(find.text('Verify Your Identity'), findsOneWidget);
    });

    testWidgets(
        'unverified resident is blocked by identity check before applying for a '
        'Barangay ID', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final applyCard = find.text('Apply for Barangay ID');
      await tester.ensureVisible(applyCard);
      await tester.tap(applyCard);
      await tester.pumpAndSettle();

      expect(find.text('Verify Your Identity'), findsOneWidget);
    });

    testWidgets(
        'pending resident sees the under-review dialog when requesting a document',
        (tester) async {
      await tester.pumpWidget(harness(userStatus: 'PENDING'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Barangay Clearance'));
      await tester.pumpAndSettle();

      expect(find.text('Account Under Review'), findsOneWidget);
    });
  });
}
