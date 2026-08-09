# Dashboard UI — Design Spec

**Date:** 2026-06-03
**Status:** Approved (concept) — pending written-spec review
**Visual reference:** `assets/ss1.png`

## Goal

Replace the placeholder `/dashboard` route with a real home dashboard screen
that visually matches `assets/ss1.png`, wired to a `DashboardCubit` for
content (updates, document types, verification state). User name and avatar
are hardcoded in this pass.

## Scope decisions (confirmed with user)

- **Functionality:** UI + state/data wiring (cubit-backed content), not just static UI.
- **User info:** Hardcoded — name `"Henry"`, avatar from a bundled asset/placeholder. Wire to auth user in a later pass.
- **Card taps:** Navigate to a generic placeholder ("coming soon") route, passing the item title.

## Feature structure

Mirrors the existing `features/auth` clean-architecture layout:

```
lib/features/dashboard/
  domain/entities/
    update_item.dart          # carousel slide model
    document_type.dart        # request-document card model
  presentation/
    cubit/
      dashboard_cubit.dart     # loadDashboard() seeds in-memory data
      dashboard_state.dart     # Equatable state
    views/
      dashboard_view.dart      # screen scaffold, composes widgets
    widgets/
      dashboard_header.dart     # avatar + greeting + menu button
      updates_carousel.dart     # PageView banner + dot indicators
      verify_identity_banner.dart
      document_card.dart        # single pastel request card
      apply_id_card.dart        # wide navy CTA card
```

## State / data wiring

`DashboardState` (Equatable) holds:
- `List<UpdateItem> updates` — carousel slides (id, optional image/placeholder, optional title).
- `List<DocumentType> documents` — the request-document cards (id, label, tint key).
- `bool isVerified` — drives visibility of the orange verify-identity banner (`false` in seed data).
- a status enum (`initial`/`loading`/`loaded`) for future async loads.

`DashboardCubit.loadDashboard()` populates the state from hardcoded seed lists,
structured so a repository/datasource can replace the seed source later without
changing the view. No network in this pass.

`UpdateItem` and `DocumentType` are plain immutable entities (Equatable).
`DocumentType` carries a `tint` enum (`peach`/`blue`/`pink`/`green`) rather than a
raw color, so the color mapping stays centralized in the widget/theme layer.

## Layout (top → bottom)

White `Scaffold`, `SafeArea`, scrollable `SingleChildScrollView`,
`flutter_screenutil` (`.w`/`.h`/`.sp`) sizing, Poppins via `AppTextStyles`,
subtle `flutter_animate` entrance fades/slides.

1. **Header** (`dashboard_header.dart`) — circular avatar (asset) + "Hi, Henry!"
   ("Hi," greeting in grey, "Henry!" bold navy) on the left; circular grey
   hamburger button on the right that opens an end `Drawer` (drawer contents:
   minimal stub list for now).
2. **Updates** (`updates_carousel.dart`) — "Updates" section title; a `PageView`
   of rounded banner cards (grey placeholder, slight peek of the next slide via
   `viewportFraction`); animated dot indicators below (active dot wider/navy).
3. **Verify-identity banner** (`verify_identity_banner.dart`) — orange
   `AppColors.ctaGradient` rounded card with a warning-triangle icon,
   "You're Almost Ready!" title and the "Verify your identity to unlock all
   available services and requests." subtitle. Rendered only when `!isVerified`.
4. **Request Document** — "Request Document" section title; a 2×2 grid
   (`GridView`/`Wrap`) of `DocumentCard`s. Each card: pastel tint background,
   label bottom-left, circular white arrow chip top-right. Tints in image order:
   Barangay Clearance = peach, Certificate of Residency = blue,
   Certificate of Indigency = pink, Barangay Certification = green.
   Tap → placeholder route with the card label.
5. **Apply for Barangay ID** (`apply_id_card.dart`) — full-width navy
   `AppColors.primaryGradient` card with a subtle wave motif, ID-card icon,
   "Apply for Barangay ID" label, and a white arrow chip. Tap → placeholder route.

## Theme additions

Add four pastel tint constants to `AppColors` (centralized), e.g.
`cardPeach`, `cardBlue`, `cardPink`, `cardGreen`, plus matching label colors if
the label uses a darker shade of each tint. No changes to existing brand colors.

## Routing

- `app_router.dart`: replace the `_PlaceholderScreen`-backed `/dashboard` route
  with `DashboardView` wrapped in `BlocProvider(create: (_) => DashboardCubit()..loadDashboard())`.
- Add a generic placeholder route (e.g. `/coming-soon`, name `comingSoon`) that
  reads a `title` from `state.extra` and renders a simple "coming soon" screen.
  Add corresponding `RoutePaths.comingSoon` / `RouteNames.comingSoon` constants.
  Document cards and the Apply-ID card navigate here with their title.

## Dependencies

No new packages. `PageView` (Flutter SDK) for the carousel; `flutter_animate`
(already in pubspec) for entrance animations.

## Out of scope (later passes)

- Real auth-user name/avatar binding.
- Real destinations for document requests and Barangay ID application.
- Real "Updates" content / backend feed.
- Drawer navigation targets.
- Bottom navigation bar (not present in the reference image).

## Testing

- Widget test: `DashboardView` renders header greeting, the 4 document card
  labels, the verify banner when `isVerified == false`, and hides it when `true`.
- Cubit test: `loadDashboard()` emits a loaded state with non-empty
  `documents` and the expected `isVerified` seed value.