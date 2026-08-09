// test/terms_conditions_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/legal/presentation/views/terms_conditions_view.dart';

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => const MaterialApp(home: TermsConditionsView()),
    );

void main() {
  group('TermsConditionsView', () {
    testWidgets('renders the title and all twelve section headings',
        (tester) async {
      await tester.pumpWidget(_harness());

      expect(find.text('Terms and Conditions'), findsOneWidget);
      expect(find.text('Effective Date: July 4, 2026'), findsOneWidget);
      expect(find.text('Acceptance of Terms'), findsOneWidget);
      expect(find.text('Eligibility'), findsOneWidget);
      expect(find.text('Description of Service'), findsOneWidget);
      expect(find.text('User Accounts and Responsibilities'), findsOneWidget);
      expect(find.text('Acceptable Use'), findsOneWidget);
      expect(find.text('Document Requests and Processing'), findsOneWidget);
      expect(find.text('Service Availability'), findsOneWidget);
      expect(find.text('Limitation of Liability'), findsOneWidget);
      expect(find.text('Termination'), findsOneWidget);
      expect(find.text('Governing Law'), findsOneWidget);
      expect(find.text('Changes to These Terms'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
    });
  });
}
