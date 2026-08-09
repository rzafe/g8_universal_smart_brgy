import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_barangay/config/routes/route_paths.dart';
import 'package:smart_barangay/features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';
import 'package:smart_barangay/features/my_requests/presentation/cubit/my_requests_cubit.dart';
import 'package:smart_barangay/features/my_requests/presentation/views/my_requests_view.dart';
import 'package:smart_barangay/features/my_requests/presentation/views/request_details_view.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/status_filter_chips.dart';

class _FakeMyRequestsRemoteDataSource implements MyRequestsRemoteDataSource {
  @override
  Future<Map<String, dynamic>> listMyRequests() async => {
        'status': true,
        'data': [
          {
            'application_number': 'BC-0009878',
            'document_type': 'CLEARANCE',
            'status': 'SCHEDULED',
            'created_at': '2026-06-09T10:00:00',
          },
          {
            'application_number': 'CI-0001111',
            'document_type': 'INDIGENCY',
            'status': 'PENDING',
            'created_at': '2026-06-08T10:00:00',
          },
        ],
      };
}

/// Fails the first [failCount] calls (returns `status: false`), then
/// succeeds — used to verify the error state's retry button re-invokes
/// `loadRequests()` and can recover.
class _FlakyMyRequestsRemoteDataSource implements MyRequestsRemoteDataSource {
  _FlakyMyRequestsRemoteDataSource({this.failCount = 1});

  final int failCount;
  int callCount = 0;

  @override
  Future<Map<String, dynamic>> listMyRequests() async {
    callCount++;
    if (callCount <= failCount) {
      return {'status': false};
    }
    return {
      'status': true,
      'data': [
        {
          'application_number': 'BC-0009878',
          'document_type': 'CLEARANCE',
          'status': 'SCHEDULED',
          'created_at': '2026-06-09T10:00:00',
        },
      ],
    };
  }
}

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

Widget _harnessWith(MyRequestsRemoteDataSource ds) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: BlocProvider(
          create: (_) => MyRequestsCubit(ds)..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
    );

void main() {
  group('MyRequestsView', () {
    testWidgets('renders header, counters, and both requests', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Certificate of Indigency'), findsOneWidget);
      expect(find.text('CI-0001111'), findsOneWidget);
    });

    testWidgets('filter chip narrows the visible list', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.descendant(
        of: find.byType(StatusFilterChips),
        matching: find.text('Scheduled'),
      ));
      await tester.pump();

      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('CI-0001111'), findsNothing);
    });

    testWidgets('search field narrows the visible list', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'indigency');
      await tester.pump();

      expect(find.text('CI-0001111'), findsOneWidget);
      expect(find.text('BC-0009878'), findsNothing);
    });

    testWidgets('tapping a request card navigates to Request Details',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.text('BC-0009878'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestDetailsView), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
    });

    testWidgets(
        'error state shows a retry button that reloads and recovers',
        (tester) async {
      final ds = _FlakyMyRequestsRemoteDataSource(failCount: 1);
      await tester.pumpWidget(_harnessWith(ds));
      await tester.pump();

      // First load fails -> error UI with a Retry button, no dead-end text.
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('Pull to refresh'), findsNothing);
      expect(ds.callCount, 1);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      // Second call succeeds -> the list renders and error UI is gone.
      expect(ds.callCount, 2);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
  });
}
