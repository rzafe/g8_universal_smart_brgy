// test/privacy_policy_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/legal/presentation/views/privacy_policy_view.dart';

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => const MaterialApp(home: PrivacyPolicyView()),
    );

void main() {
  group('PrivacyPolicyView', () {
    testWidgets('renders the title and all ten section headings',
        (tester) async {
      await tester.pumpWidget(_harness());

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Effective Date: July 4, 2026'), findsOneWidget);
      expect(find.text('Introduction'), findsOneWidget);
      expect(find.text('Information We Collect'), findsOneWidget);
      expect(find.text('How We Use Your Information'), findsOneWidget);
      expect(find.text('Data Sharing and Disclosure'), findsOneWidget);
      expect(find.text('Data Security'), findsOneWidget);
      expect(find.text('Data Retention'), findsOneWidget);
      expect(find.text('Your Rights'), findsOneWidget);
      expect(find.text("Children's Privacy"), findsOneWidget);
      expect(find.text('Changes to This Policy'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
    });
  });
}
