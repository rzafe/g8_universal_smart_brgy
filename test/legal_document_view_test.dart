// test/legal_document_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/core/widgets/legal_document_view.dart';

Widget _harness(String title, List<LegalSection> sections) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, child) => MaterialApp(
        home: LegalDocumentView(title: title, sections: sections),
      ),
    );

void main() {
  group('LegalDocumentView', () {
    testWidgets('renders the title and every section heading and body',
        (tester) async {
      const sections = [
        LegalSection(heading: 'Introduction', body: 'This is the intro body.'),
        LegalSection(heading: 'Contact Us', body: 'Contact the office.'),
      ];
      await tester.pumpWidget(_harness('Test Document', sections));

      expect(find.text('Test Document'), findsOneWidget);
      expect(find.text('Introduction'), findsOneWidget);
      expect(find.text('This is the intro body.'), findsOneWidget);
      expect(find.text('Contact Us'), findsOneWidget);
      expect(find.text('Contact the office.'), findsOneWidget);
    });

    testWidgets('renders sections in the given order', (tester) async {
      const sections = [
        LegalSection(heading: 'First', body: 'First body.'),
        LegalSection(heading: 'Second', body: 'Second body.'),
      ];
      await tester.pumpWidget(_harness('Ordered Document', sections));

      final firstIndex = tester.getTopLeft(find.text('First')).dy;
      final secondIndex = tester.getTopLeft(find.text('Second')).dy;
      expect(firstIndex, lessThan(secondIndex));
    });

    testWidgets('renders the effective date when provided', (tester) async {
      const sections = [
        LegalSection(heading: 'Introduction', body: 'Body.'),
      ];
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, child) => const MaterialApp(
          home: LegalDocumentView(
            title: 'Dated Document',
            effectiveDate: 'July 4, 2026',
            sections: sections,
          ),
        ),
      ));

      expect(find.text('Effective Date: July 4, 2026'), findsOneWidget);
    });

    testWidgets('omits the effective date line when not provided',
        (tester) async {
      const sections = [
        LegalSection(heading: 'Introduction', body: 'Body.'),
      ];
      await tester.pumpWidget(_harness('Undated Document', sections));

      expect(find.textContaining('Effective Date'), findsNothing);
    });
  });
}
