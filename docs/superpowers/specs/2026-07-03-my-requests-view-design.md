# My Requests View — Design

## Problem

The "My Requests" screen doesn't exist. Every entry point (drawer tile, dashboard tile, and the "Track Request" button on all 4 certificate success screens) routes to a generic `/coming-soon` placeholder. The backend already has 4 separate `list_*_requests` actions (one per certificate type) that are unused by the app. A Figma design exists (node `194:338`, file `BxdxrOhie8ta0lvir0d6Qr`) showing a unified list with status counters, search, and filter chips.

Since there is no admin/back-office flow in this codebase, every row in `app_document_requests.status` is always `'PENDING'` today (confirmed: no code path ever transitions it). The UI must reflect real data, not aspirational statuses.

## Scope decisions

- Match the Figma layout exactly, but relabel the "Processing" status card/chip to **"Pending"** (the only status that exists in practice); keep "Completed", "Scheduled", "Rejected" for forward-compatibility even though they don't occur yet.
- Covers all 4 certificate types (Indigency, Clearance, Residency, Barangay Certification) via `app_document_requests`. Barangay ID is excluded (separate tables/flow, out of scope).
- One new unified backend action `list_my_requests` (single query/round trip) rather than 4 client-side calls or per-type reuse.
- No status-transition logic is added — read-only display of whatever `status` string is stored.
- Tapping a request card shows a "Coming soon" snackbar — no detail screen in this phase.
- Search and status-filter are client-side over the single loaded list (a resident's own request count is small; avoids extra round trips).

## Backend

New `backend/functions/smart_barangay_main/endpoints/my_requests.py`:

```python
def list_my_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    cur.execute(
        "SELECT application_number, document_type, status, created_at "
        "FROM app_document_requests WHERE user_id=%s ORDER BY created_at DESC",
        (user_id,),
    )
    rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    return ok({"status": True, "data": rows})
```

Registered as `list_my_requests` in `lambda_function.py`'s action router, alongside the existing `list_*_requests` actions (those stay as-is, unused but untouched). No schema changes — `app_document_requests` and its `status` column already exist (see `2026-07-03-unified-document-requests-design.md`).

New test file `tests/test_endpoint_my_requests.py`: asserts the action returns only the calling user's rows across all 4 document types, ordered by `created_at DESC`, and rejects unauthenticated calls.

## Flutter

New feature module `lib/features/my_requests/`, following the existing lightweight pattern used by `dashboard` (datasource → cubit → view, no repository layer):

- `data/datasources/my_requests_remote_datasource.dart` — `MyRequestsRemoteDataSource.listMyRequests()` calls `postMultipart(endpoint: 'list_my_requests', ...)`.
- `domain/entities/request_summary.dart` — `RequestSummary` (`applicationNumber`, `documentType`, `status`, `createdAt`) plus a `documentType` → display label/icon/tint mapping (`BARANGAY_CERT` → "Barangay Certification", etc.), mirroring the existing `DocumentTint` pattern in `dashboard/domain/entities/document_type.dart`.
- `presentation/cubit/my_requests_cubit.dart` + `my_requests_state.dart` — loads the list once (`loadRequests()`), holds loading/error/loaded state, and exposes derived status counts + a `filter(query, status)` that operates on the cached list (no re-fetch per keystroke/chip tap).
- `presentation/views/my_requests_view.dart` — the screen, structured per the Figma layout: header (back button, "My Requests" title, menu icon reusing `app_drawer`'s open action) → 2×2 status count grid → search field + filter button → filter chips (All/Completed/Pending/Scheduled/Rejected) → "All" section label (updates to the active chip's label) → scrollable request list.
- `presentation/widgets/`: `status_summary_grid.dart`, `status_filter_chips.dart`, `request_list_item.dart` (colored icon chip by document type, name + tracking number, status pill + date).

Visual tokens: use the app's existing `AppColors` (status colors, pastel card tints, greys) and `AppTextStyles` (Poppins-based) instead of the Figma export's raw Montserrat/hex values, so the screen matches the rest of the app. Status pill colors: Completed→`AppColors.success` tint, Pending→`cardBlue`/blue tint (reusing the hourglass icon from the "Processing" slot), Scheduled→`cardPeach` tint, Rejected→`AppColors.error` tint.

Tapping a `request_list_item` shows `ScaffoldMessenger.showSnackBar` with "Coming soon".

## Routing

- Add `RoutePaths.myRequests = '/my-requests'` and a matching `RouteNames` entry.
- Register a `GoRoute` wrapping the view in `BlocProvider(create: (_) => MyRequestsCubit(MyRequestsRemoteDataSource(ApiClient()))..loadRequests())`.
- Repoint to `context.push(RoutePaths.myRequests)`:
  - `lib/core/widgets/app_drawer.dart` (currently `_openComingSoon(context, 'My Requests')`, lines ~114-119)
  - `lib/features/dashboard/presentation/views/dashboard_view.dart` (same pattern, lines ~108-119)
  - The "Track Request" button on all 4 success views (`indigency_success_view.dart`, and the equivalent in `clearance`, `certificate_residency`, `barangay_certification`), currently pushing `/coming-soon` with title `'Track Request'`.
  - The Barangay ID success view's "Track Request" button stays on `/coming-soon` (Barangay ID requests are excluded from `list_my_requests`, so there is nothing for it to navigate to).

## Out of scope

- No status-transition/admin endpoints.
- No request-detail screen.
- No Barangay ID requests in the unified list.
- No server-side search/filter/pagination.
