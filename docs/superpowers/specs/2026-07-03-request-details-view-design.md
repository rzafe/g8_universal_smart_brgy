# Request Details View — Design

## Problem

Tapping a request card in the "My Requests" screen currently shows a "Coming soon" snackbar — there's no detail view. A Figma design exists (node `194:1124`, "status", file `BxdxrOhie8ta0lvir0d6Qr`) showing a request-details/status screen: header, icon + document type + tracking number, a 5-stage status timeline, an Appointment Details card, Requirements list, Notes & Instructions list, and a "Need Help?" contact card.

None of the Appointment Details (date/time/venue), Requirements, or Notes & Instructions content is backed by per-request data in `app_document_requests` — that table only has `application_number`, `document_type`, `status` (a single current value, not a stage history), and `created_at`.

## Scope decisions

- **No new backend endpoint.** All data shown (document type, tracking number, status, submission date) is already returned by the existing `list_my_requests` endpoint and already flows into the Flutter `RequestSummary` entity used by the My Requests list. The details screen receives the tapped `RequestSummary` via navigation — no extra network round trip.
- **Status timeline is 2 entries, not Figma's 5 fake stages.** Since the backend stores one current status, not a stage history, fabricating "Under Review"/"In Service" as separately-dated completed steps would be dishonest. Timeline shows: (1) "Submitted" — always done, dated from `createdAt`; (2) one current-status entry reflecting the real `status` value (Completed/Pending/Scheduled/Rejected), with status-specific color and description text, reusing the same status→color mapping already established in `RequestListItem`/`StatusSummaryGrid` (Completed→green, Pending→blue, Scheduled→peach, Rejected→red).
- **Requirements and Notes & Instructions are hardcoded generic copy**, identical for every request regardless of document type — matching the Figma text verbatim. Not sourced from any backend field.
- **Appointment Details card is shown but with blank values.** The card and its 3 labels (Date, Time, Venue/Location) render, but each value shows `—` since no such data is stored anywhere yet.
- **"Need Help?" card is omitted entirely** per explicit instruction.
- Tapping a request card in `MyRequestsView` (currently `_comingSoon(context)`) now navigates to this new screen instead, passing the tapped `RequestSummary`.

## Flutter

New view in the existing `lib/features/my_requests/` module — no new cubit, no new datasource, this is a pure presentational screen:

- `presentation/views/request_details_view.dart` — `RequestDetailsView({required RequestSummary request})`, a `StatelessWidget`. Structure, top to bottom:
  1. Header: back button + "Status" title (matches Figma's literal title copy).
  2. Icon circle (reusing `RequestListItem`'s document-type→icon/tint mapping) + `request.documentTypeLabel` + `request.applicationNumber`.
  3. "Status Timeline" section — two timeline rows (see below).
  4. "Appointment Details" card — Date/Time/Venue rows, each value hardcoded to `'—'`.
  5. "Requirements" card — hardcoded bullet list (Valid Government ID, Proof of Residency, Supporting Documents, Photocopies (if required)) — same 4 items regardless of `documentType`.
  6. "Notes & Instructions" card — hardcoded bullet list (Arrive 15 minutes early, Bring original copies of all documents, Late arrivals may need to be rescheduled).

  No "Need Help?" card.

- Timeline row 1 (Submitted): always rendered, checkmark icon, "Submitted" label, description "Your request has been received and is awaiting review.", date from `request.displayDate`.
- Timeline row 2 (current status), based on `request.status.toUpperCase()`:
  - `COMPLETED` → green, "Completed", "Your request has been successfully completed."
  - `SCHEDULED` → peach, "Scheduled", "Your appointment has been confirmed."
  - `REJECTED` → red, "Rejected", "Your request could not be approved. Please review the requirements and resubmit if needed."
  - anything else (today, always `PENDING`) → blue, "Pending", "Your request has been received and is awaiting review."

  This mapping/logic lives in a small private helper inside `request_details_view.dart` (no new entity method needed — it's presentation-only, same pattern as `RequestListItem`'s `_statusStyle`/`_statusLabel`).

## Routing

- Add `RoutePaths.requestDetails = '/my-requests/details'` and matching `RouteNames.requestDetails`.
- Register a `GoRoute` with `builder: (context, state) => RequestDetailsView(request: state.extra as RequestSummary)`.
- In `MyRequestsView`, the `RequestListItem`'s `onTap` changes from `_comingSoon(context)` to `context.push(RoutePaths.requestDetails, extra: r)` (where `r` is the `RequestSummary` for that card).
- The filter (tune) button's tap still shows the "Coming soon" snackbar — unchanged, out of scope for this feature.

## Out of scope

- No backend/API changes.
- No real appointment scheduling data (date/time/venue) — always blank dashes.
- No per-document-type variation in Requirements/Notes copy.
- No "Need Help?" contact card.
- No pull-to-refresh or re-fetch on this screen — it's a static render of data already in memory.
