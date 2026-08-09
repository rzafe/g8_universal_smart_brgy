import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/clearance/data/datasources/clearance_remote_datasource.dart';
import 'package:smart_barangay/features/clearance/domain/entities/clearance_application.dart';
import 'package:smart_barangay/features/clearance/presentation/cubit/clearance_cubit.dart';
import 'package:smart_barangay/features/clearance/presentation/cubit/clearance_state.dart';
import 'package:smart_barangay/features/clearance/presentation/views/clearance_application_view.dart';

/// Stand-in for the backend `submit_clearance` call (no network in tests).
class _FakeClearanceRemoteDataSource implements ClearanceRemoteDataSource {
  @override
  Future<Map<String, dynamic>> submitClearance(ClearanceApplication d) async => {
        'status': true,
        'application_number': 'BC123456',
        'document_type': 'Barangay Clearance',
        'submission_date': '2026-06-04 10:00:00',
      };

  @override
  Future<List<String>> getLocations({
    String? region,
    String? province,
    String? city,
  }) async {
    // Mirror the backend cascade: each provided parent drills one level deeper.
    if (region == null) return const ['REGION III'];
    if (province == null) return const ['BATAAN'];
    if (city == null) return const ['BALANGA CITY'];
    return const ['POBLACION'];
  }
}

void main() {
  ClearanceCubit makeCubit() =>
      ClearanceCubit(_FakeClearanceRemoteDataSource());

  group('ClearanceCubit', () {
    test('nextStep/prevStep respect bounds', () {
      final cubit = makeCubit();
      expect(cubit.state.currentStep, 0);

      cubit.prevStep();
      expect(cubit.state.currentStep, 0); // cannot go below 0

      cubit.nextStep();
      cubit.nextStep();
      cubit.nextStep();
      cubit.nextStep(); // 5th call clamps at last step
      expect(cubit.state.currentStep, ClearanceState.totalSteps - 1);

      cubit.close();
    });

    test('submit produces a result and submitted status', () async {
      final cubit = makeCubit();
      await cubit.submit();
      expect(cubit.state.status, ClearanceStatus.submitted);
      expect(cubit.state.result, isNotNull);
      expect(cubit.state.result!.applicationNumber, startsWith('BC'));
      expect(cubit.state.result!.documentType, 'Barangay Clearance');
      await cubit.close();
    });
  });

  group('ClearanceApplicationView', () {
    Widget harness() {
      return ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, child) => MaterialApp(
          home: BlocProvider(
            create: (_) => makeCubit(),
            child: const ClearanceApplicationView(),
          ),
        ),
      );
    }

    testWidgets('renders step 1 and blocks advance when fields are empty',
        (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      expect(find.text('Request Details'), findsOneWidget);
      expect(find.text('Step 1/4'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tapping Continue with empty required fields should not advance.
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1/4'), findsOneWidget);
      expect(find.text('Applicant Information'), findsNothing);
    });
  });
}
