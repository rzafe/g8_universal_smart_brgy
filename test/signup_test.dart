import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/core/network/api_client.dart';
import 'package:smart_barangay/features/auth/data/datasources/locations_remote_datasource.dart';
import 'package:smart_barangay/features/auth/domain/entities/signup_data.dart';
import 'package:smart_barangay/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_barangay/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:smart_barangay/features/auth/presentation/cubit/signup_cubit.dart';
import 'package:smart_barangay/features/auth/presentation/views/signup_view.dart';

/// Minimal AuthRepository so SignupView's AuthBloc can resolve. These tests only
/// exercise step navigation, not a real submission.
class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Map<String, dynamic>> login({
    required String mobileNumber,
    required String mpin,
  }) async =>
      {'status': false};

  @override
  Future<Map<String, dynamic>> register(SignupData data) async =>
      {'status': true, 'user_profile_id': '1', 'data': <String, dynamic>{}};

  @override
  Future<void> logout() async {}

  @override
  Future<bool> isLoggedIn() async => false;
}

/// Canned address cascade so the Address step has options without hitting the
/// network.
class _FakeLocations extends LocationsRemoteDataSource {
  _FakeLocations() : super(ApiClient());

  @override
  Future<List<String>> getLocations({
    String? region,
    String? province,
    String? municipality,
  }) async {
    if (region == null) return const ['Region IV-A'];
    if (province == null) return const ['Laguna'];
    if (municipality == null) return const ['Calamba'];
    return const ['Barangay 1'];
  }
}

void main() {
  group('SignupView', () {
    Widget harness() {
      return ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, child) => MaterialApp(
          // Force the Material (Android) branch of AppTextField so the test
          // can target its TextFormField regardless of host platform.
          theme: ThemeData(platform: TargetPlatform.android),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>(
                create: (_) => AuthBloc(_FakeAuthRepository()),
              ),
              BlocProvider<SignupCubit>(
                create: (_) => SignupCubit(_FakeLocations()),
              ),
            ],
            child: const SignupView(),
          ),
        ),
      );
    }

    testWidgets('renders step 1 and blocks advance when fields are empty',
        (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      expect(find.text('Personal Information'), findsOneWidget);
      expect(find.text('Step 1/3'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      // Tapping Next with empty required fields must not advance.
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Step 1/3'), findsOneWidget);
      expect(find.text('Address'), findsNothing);
    });

    testWidgets('advances to the Address step when personal info is valid',
        (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      // First / Middle / Last name fields.
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(3));
      await tester.enterText(fields.at(0), 'Juan');
      await tester.enterText(fields.at(2), 'Dela Cruz');

      // Sex is required — pick it from the dropdown. Two dropdowns exist
      // (Suffix, then Sex); Sex is the second.
      final sexDropdown = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.ensureVisible(sexDropdown);
      await tester.tap(sexDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Male').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Address'), findsOneWidget);
      expect(find.text('Step 2/3'), findsOneWidget);
      expect(find.text('Region'), findsOneWidget);
    });
  });
}
