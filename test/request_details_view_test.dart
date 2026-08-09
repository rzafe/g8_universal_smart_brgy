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
