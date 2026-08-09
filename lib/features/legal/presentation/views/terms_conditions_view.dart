import 'package:flutter/material.dart';
import '../../../../core/widgets/legal_document_view.dart';

class TermsConditionsView extends StatelessWidget {
  const TermsConditionsView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      heading: 'Acceptance of Terms',
      body:
          'By downloading, accessing, or using Smart Barangay 360, you agree '
          'to be bound by these Terms and Conditions. If you do not agree, '
          'please do not use the app.',
    ),
    LegalSection(
      heading: 'Eligibility',
      body:
          'You must be a registered resident of the barangay to use the '
          'document request services offered through this app.',
    ),
    LegalSection(
      heading: 'Description of Service',
      body:
          'Smart Barangay 360 allows residents to apply for barangay '
          'documents such as clearances, certificates, and IDs, and to track '
          'the status of their requests online.',
    ),
    LegalSection(
      heading: 'User Accounts and Responsibilities',
      body:
          'You are responsible for providing accurate information when '
          'using the app and for keeping your MPIN and account credentials '
          'confidential.',
    ),
    LegalSection(
      heading: 'Acceptable Use',
      body:
          'You agree not to submit false information, impersonate another '
          'resident, or misuse the app in any way that could harm the '
          'barangay or other users.',
    ),
    LegalSection(
      heading: 'Document Requests and Processing',
      body:
          'All requests submitted through the app are reviewed and '
          'processed by barangay staff. Approval is not guaranteed and '
          'depends on your eligibility and the documents you provide.',
    ),
    LegalSection(
      heading: 'Service Availability',
      body:
          "The app may occasionally be unavailable due to maintenance or "
          "circumstances outside the barangay's control. We will try to "
          "minimize any disruption.",
    ),
    LegalSection(
      heading: 'Limitation of Liability',
      body:
          'The barangay is not liable for delays or issues caused by '
          'inaccurate information you submit or by events beyond its '
          'reasonable control.',
    ),
    LegalSection(
      heading: 'Termination',
      body:
          'Access to the app may be suspended or terminated if you violate '
          'these Terms or use the service fraudulently.',
    ),
    LegalSection(
      heading: 'Governing Law',
      body:
          'These Terms are governed by the laws of the Republic of the '
          'Philippines and applicable local barangay ordinances.',
    ),
    LegalSection(
      heading: 'Changes to These Terms',
      body:
          'These Terms may be updated from time to time. Continued use of '
          'the app after changes are posted means you accept the updated '
          'Terms.',
    ),
    LegalSection(
      heading: 'Contact Us',
      body:
          'If you have questions about these Terms and Conditions, please '
          'contact your barangay office.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Terms and Conditions',
      effectiveDate: 'July 4, 2026',
      sections: _sections,
    );
  }
}
