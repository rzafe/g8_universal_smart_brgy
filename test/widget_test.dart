import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/app.dart';
import 'package:smart_barangay/features/splash/splash_view.dart';
import 'package:smart_barangay/features/auth/presentation/views/login_view.dart';
import 'package:smart_barangay/features/auth/presentation/views/mpin_view.dart';

void main() {
  testWidgets('App boots to splash, then auto-advances to login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBarangayApp());
    await tester.pump();

    // Lands on the splash (landing) screen first.
    expect(find.byType(SplashView), findsOneWidget);

    // Advance past the splash timer so it fires and navigates. This also
    // drains the pending timer that would otherwise outlive the test tree.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets('Login → enter mobile number → Next navigates to MPIN',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBarangayApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    // On the login screen, type a 10-digit national mobile number (the +63
    // code is fixed). The Mobile Number field is the only editable text field.
    await tester.enterText(find.byType(EditableText), '9123456789');
    await tester.pump();

    // Tap Next (scroll it into view first — it sits near the bottom).
    final nextBtn = find.text('Next');
    await tester.ensureVisible(nextBtn);
    await tester.tap(nextBtn);
    // Fixed pumps rather than pumpAndSettle: the MPIN screen's PIN field has a
    // repeating cursor animation that never settles.
    await tester.pump(); // process the tap → context.go
    await tester.pump(const Duration(milliseconds: 500)); // page transition

    // The MPIN screen is shown with the normalized username (0 + the 10 digits).
    expect(find.byType(MpinView), findsOneWidget);
    expect(find.text('Enter PIN'), findsOneWidget);
    expect(find.text('09123456789'), findsOneWidget);
  });
}
