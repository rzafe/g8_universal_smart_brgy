# Barangay ID Application — Design Spec

**Date:** 2026-06-03
**Status:** Approved
**Feature:** `lib/features/barangay_id/`

## Goal

A 5-step Barangay ID application wizard reachable from the dashboard's
"Apply for Barangay ID" card, ending in a success confirmation screen. Visual
design and field set are defined by `assets/ss1.png … ss5.png`.

## Approach

Mirror the existing, proven `clearance` wizard pattern, but **fully
self-contained** under `lib/features/barangay_id/` — its own header/progress
widgets, no shared edits to the clearance feature. The only new building block
is a real document-upload tile backed by `image_picker`.

Reuses shared `core/widgets`: `AppTextField`, `AppDropdownField`,
`AppDateField`. Reuses theme tokens: `AppColors.wizardGradient`,
`AppColors.primary`, `AppTextStyles`, `AppConfig.borderRadius`.

## Steps & Fields

`*` = required (blocks Continue).

1. **Applicant Information** — First Name*, Middle Name, Last Name*, Sex* (dd),
   Civil Status* (dd), Date of Birth* (date), Place of Birth*, Nationality*,
   Email Address*, Contact Number*.
2. **Residential Address** — House No. & Street Address*, Sitio/Purok/Subdivision*,
   Barangay* (dd), Years of Residency*.
3. **Identification Details** — Occupation*, Blood Type* (dd), Emergency Contact
   Name*, Emergency Contact Number*, Relationship to Emergency Contact* (dd).
4. **Verification Documents** — Applicant Photo* (required), Valid Government ID*
   (required), Proof of Residency (optional), Birth Certificate (optional).
   Each is a tap-to-pick tile.
5. **Review** — read-only summary of steps 1–4 + Submit.

**Success page** — application number (`BID<timestamp>`), Document Type
"Barangay ID", submission date. Layout matches the clearance success screen.

## Components

- `domain/entities/barangay_id_application.dart` — `BarangayIdApplication`
  (Equatable, `copyWith`), `UploadedDoc` (path + name), `BarangayIdResult`.
- `domain/entities/barangay_id_options.dart` — static dropdown lists (sexes,
  civil statuses, blood types, relationships, barangays).
- `presentation/cubit/barangay_id_cubit.dart` — `update()`, `setDocument()`,
  `nextStep()`, `prevStep()`, `submit()` (mock).
- `presentation/cubit/barangay_id_state.dart` — `totalSteps = 5`, status enum.
- `presentation/widgets/id_step_header.dart`, `id_progress.dart` — self-contained
  copies of the clearance header/progress widgets.
- `presentation/widgets/document_upload_tile.dart` — idle (dashed icon + caption)
  → picked (thumbnail + filename + remove ×). Opens a Camera/Gallery bottom sheet.
- `presentation/widgets/step_*.dart` — five step bodies (steps 1–3 + verification
  + review).
- `presentation/views/barangay_id_application_view.dart`,
  `barangay_id_success_view.dart`.

## Upload Behavior

Tap a tile → modal bottom sheet (Camera / Gallery) → `ImagePicker().pickImage`.
On success the tile shows the image thumbnail, filename, and a remove button.
Stored in state as `UploadedDoc(path, name)`. Required tiles are validated in the
view's `_onPrimary` before advancing from step 4.

## Dependencies / Native Setup

- Add `image_picker: ^1.1.2`.
- iOS `Runner/Info.plist`: `NSCameraUsageDescription`,
  `NSPhotoLibraryUsageDescription`.
- Android: no extra manifest permissions needed for `image_picker` on modern
  Android (uses Photo Picker / system camera intent).

## Routing / Wiring

- `RoutePaths.barangayId = '/barangay-id'`,
  `RoutePaths.barangayIdSuccess = '/barangay-id/success'` (+ matching names).
- Register `BlocProvider<BarangayIdCubit>` in `app_router.dart`.
- Repoint `dashboard_view.dart`'s `ApplyIdCard.onTap` →
  `context.push(RoutePaths.barangayId)`.

## Submission

Mock, identical to clearance: emit submitting → submitted with a locally-built
`BarangayIdResult`. Replace with a repository call when an endpoint exists.

## Testing

`test/barangay_id_test.dart` — cubit step bounds + submit result; widget test
that step 1 renders and Continue is gated by empty required fields.
