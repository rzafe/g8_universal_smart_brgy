# Barangay Clearance Application — Design Spec

**Date:** 2026-06-03
**Status:** Approved — implementing
**Visual reference:** `assets/ss1.png` … `assets/ss5.png` (Step 1/4 → success)

## Goal

A 4-step Barangay Clearance request wizard plus a success screen, launched from
the dashboard "Barangay Clearance" card. Form state lives in a cubit; submission
is mocked (generates an application number + date) since the API base URL is a
placeholder.

## Scope decisions (confirmed)

- **Submit:** Mock — generate `BC`+digits application number and today's date, route to success. Structured for a real API later.
- **Dropdowns:** Hardcoded sample option lists. Address dropdowns are independent static lists, NOT a live PSGC cascade.
- **Entry point:** Dashboard "Barangay Clearance" card navigates into this flow.

## Feature structure

```
lib/features/clearance/
  domain/entities/
    clearance_application.dart   # immutable form model, all fields + copyWith
    clearance_options.dart       # static dropdown lists + mock result builder
  presentation/
    cubit/
      clearance_cubit.dart        # draft data, currentStep, submitStatus, result
      clearance_state.dart
    views/
      clearance_application_view.dart   # wizard host
      clearance_success_view.dart       # ss5
    widgets/
      clearance_step_header.dart    # navy circle icon + title + subtitle
      clearance_progress.dart       # gradient progress bar + "Step x/4"
      step_request_details.dart     # ss1
      step_applicant_info.dart      # ss2
      step_residential_address.dart # ss3
      step_review.dart              # ss4 read-only summary
```

## Reusable core widgets (added to lib/core/widgets/)

- `AppDropdownField` — matches `AppTextField` styling (grey50 fill, rounded,
  label above, placeholder, error text). Generic over `String` values.
- `AppDateField` — read-only tappable field; opens `showDatePicker`; formats
  `MM/DD/YYYY`; same styling as `AppTextField`.

## Form fields

**Step 1 — Request Details** (icon: document)
- Requester type (dropdown): Myself, On behalf of someone else
- Purpose (dropdown): Employment, Business Permit, Scholarship, Bank/Loan,
  Travel/Passport, Police Clearance, Others
- Years of Residency (number text)

**Step 2 — Applicant Information** (icon: person)
- Relationship to Applicant (dropdown): Self, Parent, Child, Spouse, Sibling,
  Guardian, Other
- First / Middle / Last Name (text)
- Sex (dropdown): Male, Female
- Civil Status (dropdown): Single, Married, Widowed, Separated, Divorced
- Date of Birth (date)
- Place of Birth (text)
- Email Address (email text)
- Contact Number (phone text)

**Step 3 — Residential Address** (icon: home)
- Region, Province, District, City/Municipality, Barangay (dropdowns, static lists)
- House No. & Street Address (text)

**Step 4 — Review** (icon: check) — all of the above rendered read-only, grouped
under the three section titles. Submit button.

## State & data flow

`ClearanceCubit` is the single source of truth:
- `ClearanceApplication data` — draft; updated on every field change via typed
  `update*` methods (or one `updateField`).
- `int currentStep` (0–3).
- `ClearanceStatus status` (editing / submitting / submitted).
- `ClearanceResult? result` — application number + document type + submission date.

`nextStep()` / `prevStep()`; host validates the visible step `Form` before
`nextStep()`. `submit()` sets submitting → builds a mock `ClearanceResult` →
submitted. The Review step renders straight from `data`.

## Wizard host (clearance_application_view.dart)

Back arrow (step>0 → prevStep; step 0 → pop) + "Barangay Clearance Application"
title. `ClearanceStepHeader` (icon per step) + `ClearanceProgress`
(gradient bar + "Step x/4"). `IndexedStack` of the 4 step bodies (keeps each
step's controllers alive). Bottom button: **Continue** (steps 0–2) / **Submit**
(step 3). On submitted status, navigate to success.

Text controllers for steps live in the host (`Map<String, TextEditingController>`),
seeded from `data`, writing back to the cubit `onChanged` so Review stays in sync.
Dropdown/date selections write to the cubit directly.

## Success screen (clearance_success_view.dart)

Concentric-circle animated check, "Successful" pill, "Request Submitted
Successfully", details card (Application Number / Document Type / Submission
Date), info note, **Track Request** button (→ coming-soon stub) + **Back to
Home** text (→ dashboard). Reads the `ClearanceResult` passed via route extra.

## Theme addition

`AppColors.wizardGradient` — horizontal orange→purple `LinearGradient`
(begin centerLeft → centerRight), used by the progress bar fill and the
Continue/Submit button. Existing colors untouched.

## Routing

- `/clearance` (name `clearance`) → `ClearanceApplicationView` wrapped in
  `BlocProvider(create: (_) => ClearanceCubit())`.
- `/clearance/success` (name `clearanceSuccess`) → `ClearanceSuccessView`,
  reads `ClearanceResult` from `state.extra`.
- Dashboard "Barangay Clearance" card → `context.push('/clearance')`. Other
  document cards keep the coming-soon stub.

## Dependencies

No new packages. Native `showDatePicker`; `intl`-free manual `MM/DD/YYYY`
formatting; `flutter_animate` (already present) for the success check.

## Out of scope (later)

- Real API submission, real PSGC cascade, file uploads, request tracking screen,
  auth-user prefill, persistence of drafts.

## Testing

- Cubit: `nextStep`/`prevStep` bounds; `submit()` produces a result and
  `submitted` status.
- Widget: wizard renders Step 1 fields; tapping Continue (after filling required
  fields) advances to Step 2.
