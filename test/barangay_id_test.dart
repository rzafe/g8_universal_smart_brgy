import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/barangay_id/data/datasources/barangay_id_remote_datasource.dart';
import 'package:smart_barangay/features/barangay_id/domain/entities/barangay_id_application.dart';
import 'package:smart_barangay/features/barangay_id/presentation/cubit/barangay_id_cubit.dart';
import 'package:smart_barangay/features/barangay_id/presentation/cubit/barangay_id_state.dart';
import 'package:smart_barangay/features/barangay_id/presentation/views/barangay_id_application_view.dart';

/// Stand-in for the backend `submit_barangay_id` call (no network/files).
class _FakeBarangayIdRemoteDataSource implements BarangayIdRemoteDataSource {
  @override
  Future<Map<String, dynamic>> submitBarangayId(BarangayIdApplication d) async =>
      {
        'status': true,
        'application_number': 'BID123456',
        'document_type': 'Barangay ID',
        'submission_date': '2026-06-04 10:00:00',
      };

  @override
  Future<String?> getDocumentUrl({String? key, String? url}) async =>
      'https://example.com/signed';

  @override
  Future<List<String>> getLocations({
    String? region,
    String? province,
    String? city,
  }) async =>
      const [];
}

void main() {
  BarangayIdCubit makeCubit() =>
      BarangayIdCubit(_FakeBarangayIdRemoteDataSource());

  group('BarangayIdCubit', () {
    test('nextStep/prevStep respect bounds', () {
      final cubit = makeCubit();
      expect(cubit.state.currentStep, 0);

      cubit.prevStep();
      expect(cubit.state.currentStep, 0); // cannot go below 0

      for (var i = 0; i < 6; i++) {
        cubit.nextStep();
      }
      expect(cubit.state.currentStep, BarangayIdState.totalSteps - 1);

      cubit.close();
    });

    test('setDocument sets then clears a slot', () {
      final cubit = makeCubit();
      expect(cubit.state.data.applicantPhoto, isNull);
      expect(cubit.state.data.requiredDocsComplete, isFalse);

      cubit.setDocument(BarangayIdDocSlot.applicantPhoto,
          const UploadedDoc(path: '/tmp/a.jpg', name: 'a.jpg'));
      cubit.setDocument(BarangayIdDocSlot.governmentId,
          const UploadedDoc(path: '/tmp/b.jpg', name: 'b.jpg'));
      expect(cubit.state.data.requiredDocsComplete, isTrue);

      cubit.setDocument(BarangayIdDocSlot.applicantPhoto, null);
      expect(cubit.state.data.applicantPhoto, isNull);
      expect(cubit.state.data.requiredDocsComplete, isFalse);

      cubit.close();
    });

    test('submit produces a Barangay ID result', () async {
      final cubit = makeCubit();
      await cubit.submit();
      expect(cubit.state.status, BarangayIdStatus.submitted);
      expect(cubit.state.result, isNotNull);
      expect(cubit.state.result!.applicationNumber, startsWith('BID'));
      expect(cubit.state.result!.documentType, 'Barangay ID');
      await cubit.close();
    });
  });

  group('BarangayIdApplicationView', () {
    Widget harness() {
      return ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, child) => MaterialApp(
          home: BlocProvider(
            create: (_) => makeCubit(),
            child: const BarangayIdApplicationView(),
          ),
        ),
      );
    }

    testWidgets('renders step 1 and blocks advance when fields are empty',
        (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      expect(find.text('Applicant Information'), findsOneWidget);
      expect(find.text('Step 1/5'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Still on step 1 — empty required fields block advancing.
      expect(find.text('Step 1/5'), findsOneWidget);
      expect(find.text('Residential Address'), findsNothing);
    });
  });
}
