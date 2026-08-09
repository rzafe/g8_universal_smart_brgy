import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/auth/presentation/views/create_pin_view.dart';
import 'package:smart_barangay/features/auth/presentation/views/otp_code_view.dart';
import 'package:smart_barangay/features/auth/presentation/views/validate_mobile_view.dart';

Widget _harness(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, __) => MaterialApp(
      theme: ThemeData(platform: TargetPlatform.android),
      home: child,
    ),
  );
}

void main() {
  group('ValidateMobileView (send OTP)', () {
    testWidgets('sends the OTP then advances with the normalized number',
        (tester) async {
      String? sent;
      String? advanced;
      await tester.pumpWidget(_harness(ValidateMobileView(
        channel: OtpChannel.sms,
        onSubmit: (id) async {
          sent = id;
          return null; // success
        },
        onNext: (id) => advanced = id,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '9171234567');
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pump(); // kick off the async submit
      await tester.pump(const Duration(milliseconds: 50));

      expect(sent, '09171234567');
      expect(advanced, '09171234567');
    });

    testWidgets('surfaces the error and does not advance on failure',
        (tester) async {
      var advanced = false;
      await tester.pumpWidget(_harness(ValidateMobileView(
        channel: OtpChannel.sms,
        onSubmit: (_) async => 'Mobile number already registered',
        onNext: (_) => advanced = true,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '9171234567');
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(advanced, isFalse);
      expect(find.text('Mobile number already registered'), findsOneWidget);
    });
  });

  group('OtpCodeView (validate OTP)', () {
    testWidgets('verifies the code then completes on success', (tester) async {
      String? verified;
      String? completed;
      await tester.pumpWidget(_harness(OtpCodeView(
        onVerify: (code) async {
          verified = code;
          return null; // success
        },
        onCompleted: (code) => completed = code,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      // pin_code_fields delays onCompleted by 300ms; then the async verify runs.
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(verified, '123456');
      expect(completed, '123456');
    });

    testWidgets('surfaces the error and does not complete on failure',
        (tester) async {
      var completed = false;
      await tester.pumpWidget(_harness(OtpCodeView(
        onVerify: (_) async => 'OTP expired or incorrect',
        onCompleted: (_) => completed = true,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '000000');
      await tester.pump();
      // pin_code_fields delays onCompleted by 300ms; then the async verify runs.
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(completed, isFalse);
      expect(find.text('OTP expired or incorrect'), findsOneWidget);
    });
  });

  group('CreatePinView (forgot-PIN reset)', () {
    testWidgets('submits the new PIN then completes on success', (tester) async {
      String? submitted;
      String? completed;
      await tester.pumpWidget(_harness(CreatePinView(
        onSubmit: (pin) async {
          submitted = pin;
          return null; // success
        },
        onCompleted: (pin) => completed = pin,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '4321');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(submitted, '4321');
      expect(completed, '4321');
    });

    testWidgets('surfaces the error and does not complete on failure',
        (tester) async {
      var completed = false;
      await tester.pumpWidget(_harness(CreatePinView(
        onSubmit: (_) async => 'OTP expired or incorrect',
        onCompleted: (_) => completed = true,
      )));
      await tester.pump();

      await tester.enterText(find.byType(TextField), '4321');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(completed, isFalse);
      expect(find.text('OTP expired or incorrect'), findsOneWidget);
    });
  });
}
