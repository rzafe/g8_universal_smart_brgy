// test/about_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smart_barangay/features/about/presentation/views/about_view.dart';

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => const MaterialApp(home: AboutView()),
    );

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Smart Barangay 360',
      packageName: 'com.example.smart_barangay',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  group('AboutView', () {
    testWidgets('renders header, name, version, description, and features',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(find.text('Smart Barangay 360'), findsWidgets);
      expect(find.text('v1.0.0 (1)'), findsOneWidget);
      expect(
        find.text(
          'Smart Barangay 360 brings barangay document requests online — '
          'apply for certificates, clearances, and IDs, and track every '
          'request from your phone.',
        ),
        findsOneWidget,
      );
      expect(find.text('What you can do'), findsOneWidget);
      expect(find.text('Apply for Barangay Clearance'), findsOneWidget);
      expect(find.text('Apply for Certificate of Residency'), findsOneWidget);
      expect(find.text('Apply for Certificate of Indigency'), findsOneWidget);
      expect(find.text('Apply for Barangay Certification'), findsOneWidget);
      expect(find.text('Apply for Barangay ID'), findsOneWidget);
      expect(find.text('Track your requests'), findsOneWidget);
      expect(find.text('© 2026 Smart Barangay 360'), findsOneWidget);
    });
  });
}
