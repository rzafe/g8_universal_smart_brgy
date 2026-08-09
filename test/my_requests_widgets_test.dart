import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/request_list_item.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/status_filter_chips.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/status_summary_grid.dart';

Widget _harness(Widget child) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  group('StatusSummaryGrid', () {
    testWidgets('renders all 4 counts and labels', (tester) async {
      await tester.pumpWidget(_harness(const StatusSummaryGrid(
        completedCount: 3,
        pendingCount: 5,
        scheduledCount: 1,
        rejectedCount: 2,
      )));

      expect(find.text('3'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
    });
  });

  group('StatusFilterChips', () {
    testWidgets('renders every filter and reports taps', (tester) async {
      String? tapped;
      await tester.pumpWidget(_harness(StatusFilterChips(
        selected: 'All',
        onSelected: (f) => tapped = f,
      )));

      for (final label in const [
        'All',
        'Completed',
        'Pending',
        'Scheduled',
        'Rejected'
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Completed'));
      expect(tapped, 'Completed');
    });
  });

  group('RequestListItem', () {
    testWidgets('renders document label, tracking number, status and date',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(_harness(RequestListItem(
        request: RequestSummary.fromJson({
          'application_number': 'BC-0009878',
          'document_type': 'CLEARANCE',
          'status': 'SCHEDULED',
          'created_at': '2026-06-09T10:00:00',
        }),
        onTap: () => tapped = true,
      )));

      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('06/09/2026'), findsOneWidget);

      await tester.tap(find.byType(RequestListItem));
      expect(tapped, isTrue);
    });
  });
}
