import 'package:flutter/material.dart';
import '../../../../core/widgets/legal_document_view.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      heading: 'Introduction',
      body:
          'This Privacy Policy explains how Smart Barangay 360 collects, uses, '
          'and protects the personal information of residents who use this '
          'app to request barangay documents and services. By using the app, '
          'you agree to the practices described here.',
    ),
    LegalSection(
      heading: 'Information We Collect',
      body:
          'We collect personal details such as your name, sex, phone number, '
          'email address, and residential address. During identity '
          'verification (KYC), we may also collect a photo of a valid '
          'government ID and a selfie. When you apply for a certificate, '
          'clearance, or barangay ID, we collect the request details you '
          'submit.',
    ),
    LegalSection(
      heading: 'How We Use Your Information',
      body:
          'Your information is used to verify your identity, process your '
          'document requests, communicate updates on the status of your '
          'requests, and improve the services offered through this app.',
    ),
    LegalSection(
      heading: 'Data Sharing and Disclosure',
      body:
          'Your information is shared only with authorized barangay office '
          'staff who process your requests. We do not sell your data to '
          'third parties. We may disclose information when required to do '
          'so by law.',
    ),
    LegalSection(
      heading: 'Data Security',
      body:
          'We use encrypted connections to transmit your data and store it '
          'securely. Access to your information is limited to barangay '
          'personnel who need it to perform their duties.',
    ),
    LegalSection(
      heading: 'Data Retention',
      body:
          'We retain your information only for as long as necessary to '
          'provide our services and to comply with legal record-keeping '
          'requirements set by the barangay and local government.',
    ),
    LegalSection(
      heading: 'Your Rights',
      body:
          'Under the Data Privacy Act of 2012 (Republic Act No. 10173), you '
          'have the right to be informed, to access, to correct, and to '
          'request the deletion of your personal information. You may '
          'exercise these rights by visiting or contacting your barangay '
          'office directly, and you may file a complaint with the National '
          'Privacy Commission (NPC) if you believe your data privacy rights '
          'have been violated.',
    ),
    LegalSection(
      heading: "Children's Privacy",
      body:
          'Smart Barangay 360 is intended for residents who are eligible to '
          'hold barangay-issued documents and is not directed at young '
          'children.',
    ),
    LegalSection(
      heading: 'Changes to This Policy',
      body:
          'We may update this Privacy Policy from time to time. Continued '
          'use of the app after changes are posted means you accept the '
          'updated policy.',
    ),
    LegalSection(
      heading: 'Contact Us',
      body:
          'If you have questions about this Privacy Policy, please contact '
          'your barangay office.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Privacy Policy',
      effectiveDate: 'July 4, 2026',
      sections: _sections,
    );
  }
}
