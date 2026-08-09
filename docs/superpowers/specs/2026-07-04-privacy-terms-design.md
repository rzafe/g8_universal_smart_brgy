# Privacy Policy & Terms and Conditions — Design

## Purpose
Add real "Privacy Policy" and "Terms and Conditions" screens, reachable from
the drawer's Settings section, so residents can review how their data is
used and what they're agreeing to.

## Scope
- One shared, reusable static-content screen component (`LegalDocumentView`)
  used by both documents.
- Two thin wrapper views supplying their own title and section content.
- Two new routes, registered like the existing `/about` route (fully
  static — no cubit/bloc, no network calls).
- Two new tiles in the drawer's existing **Settings** section.

## Shared component: `LegalDocumentView`
`lib/core/widgets/legal_document_view.dart`

```dart
class LegalSection {
  final String heading;
  final String body;
  const LegalSection({required this.heading, required this.body});
}

class LegalDocumentView extends StatelessWidget {
  final String title;
  final List<LegalSection> sections;
  const LegalDocumentView({required this.title, required this.sections});
}
```

Renders the same shell as `AboutView` (no drawer/menu — `ProfileHeader(...,
showMenu: false)`, back button, `SingleChildScrollView`). Body: for each
`LegalSection`, a bold heading (`AppTextStyles.bodyMedium` bold, matching
`ProfileSectionHeader`'s weight) followed by the body paragraph
(`AppTextStyles.bodyMedium`, `height: 1.5`), with spacing between sections.
No entrance animation needed beyond what `AboutView` already established as
optional — kept out here since these are read-heavy, static legal pages
(not a design requirement, purely YAGNI: no interactive content to animate).

## Wrapper views
- `lib/features/legal/presentation/views/privacy_policy_view.dart` —
  `PrivacyPolicyView` returns
  `LegalDocumentView(title: 'Privacy Policy', sections: _privacyPolicySections)`
- `lib/features/legal/presentation/views/terms_conditions_view.dart` —
  `TermsConditionsView` returns
  `LegalDocumentView(title: 'Terms and Conditions', sections: _termsSections)`

Each file defines its own `static const List<LegalSection>` content
constant, so the content data lives next to the screen that owns it.

## Content

### Privacy Policy sections (in order)
1. **Introduction** — what Smart Barangay 360 is and that this policy
   explains how resident data is collected, used, and protected.
2. **Information We Collect** — personal details (name, sex, phone, email,
   address), identity verification documents and selfie captured during
   KYC, and document request details submitted for certificates/clearances/
   IDs.
3. **How We Use Your Information** — to verify identity, process document
   requests, communicate status updates, and improve the service.
4. **Data Sharing and Disclosure** — shared only with the barangay office
   staff who process requests; never sold to third parties; disclosed only
   when required by law.
5. **Data Security** — encrypted transmission, secure storage, access
   limited to authorized barangay personnel.
6. **Data Retention** — data kept only as long as needed to provide
   services and meet legal record-keeping requirements.
7. **Your Rights** — residents may request to view, correct, or request
   deletion of their data by contacting the barangay office.
8. **Children's Privacy** — the app is intended for residents who can
   legally hold a barangay-issued ID/certificate; not directed at young
   children.
9. **Changes to This Policy** — policy may be updated; continued use means
   acceptance of changes.
10. **Contact Us** — reach the barangay office for privacy questions.

### Terms and Conditions sections (in order)
1. **Acceptance of Terms** — using the app means agreeing to these terms.
2. **Eligibility** — must be a registered resident of the barangay to use
   the app's services.
3. **Description of Service** — the app lets residents apply for barangay
   documents (clearance, certificates, ID) and track requests online.
4. **User Accounts and Responsibilities** — resident is responsible for
   the accuracy of submitted information and for keeping login credentials
   (MPIN) confidential.
5. **Acceptable Use** — no submitting false information, impersonating
   another resident, or misusing the service.
6. **Document Requests and Processing** — requests are reviewed and
   processed by barangay staff; approval is not guaranteed and depends on
   eligibility and submitted documents.
7. **Service Availability** — the app may be temporarily unavailable for
   maintenance or due to factors outside the barangay's control.
8. **Limitation of Liability** — the barangay is not liable for delays or
   issues caused by incorrect information submitted by the resident or by
   circumstances beyond its control.
9. **Termination** — access may be suspended for violation of these terms
   or fraudulent use.
10. **Governing Law** — governed by the laws of the Republic of the
    Philippines and applicable local barangay ordinances.
11. **Changes to These Terms** — terms may be updated; continued use means
    acceptance of changes.
12. **Contact Us** — reach the barangay office for questions about these
    terms.

Full body copy (2-4 sentences per section) is written out in the
implementation plan, not summarized further here — the plan is the source
of exact text.

## Routes
- `RoutePaths.privacyPolicy = '/privacy-policy'`,
  `RouteNames.privacyPolicy = 'privacy-policy'`
- `RoutePaths.termsConditions = '/terms-conditions'`,
  `RouteNames.termsConditions = 'terms-conditions'`
- Both registered in `app_router.dart` as simple
  `builder: (context, state) => const PrivacyPolicyView()` /
  `const TermsConditionsView()` — no `BlocProvider` needed (matches the
  post-menu-removal `/about` route, not the earlier ProfileCubit-wrapped
  version).

## Drawer wiring
In `lib/core/widgets/app_drawer.dart`, add two tiles to the existing
**Settings** section, after "Change Password" and before "Log Out":
- "Privacy Policy" (`Icons.privacy_tip_outlined`) → `_goToPrivacyPolicy`
- "Terms and Conditions" (`Icons.description_outlined` is already used by
  "My Requests" — use `Icons.gavel_outlined` instead) → `_goToTerms`

Both navigation methods follow the existing `_goToAbout` pattern exactly
(pop drawer, push route if not current route), with `active:` wired to
their respective route paths.

## Files touched
- New: `lib/core/widgets/legal_document_view.dart`
- New: `lib/features/legal/presentation/views/privacy_policy_view.dart`
- New: `lib/features/legal/presentation/views/terms_conditions_view.dart`
- Edit: `lib/config/routes/route_paths.dart`
- Edit: `lib/config/routes/route_names.dart`
- Edit: `lib/config/routes/app_router.dart`
- Edit: `lib/core/widgets/app_drawer.dart`

## Error handling
None needed — fully static content, no network calls, no async state.

## Testing
Widget tests for `LegalDocumentView` (renders title + all section
headings/bodies) and one smoke test per wrapper view confirming it passes
its specific title and first/last section heading through correctly.
