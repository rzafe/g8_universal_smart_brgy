# My Requests View Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the "coming soon" placeholder with a real "My Requests" screen (matching the Figma design) that lists a resident's document requests across all 4 certificate types, backed by a new unified backend endpoint.

**Architecture:** New backend action `list_my_requests` queries the existing `app_document_requests` table (already holds all 4 certificate types) in one call. A new Flutter feature module `lib/features/my_requests/` follows the existing lightweight `dashboard` pattern (datasource → cubit → view, no repository layer) and does client-side search/status-filtering over the single loaded list. Navigation entry points that currently push the generic coming-soon placeholder are repointed to the new screen.

**Tech Stack:** Python 3 (AWS Lambda, pymysql) on the backend; Flutter/Dart with `flutter_bloc` (Cubit), `go_router`, `flutter_screenutil`, `equatable` on the client. Tests: `pytest` (backend, via `FakeCursor`/`FakeConn` in `tests/conftest.py`), `flutter_test` (client).

## Global Constraints

- Only the `PENDING` status exists in real data today (no admin flow transitions status) — the UI must display whatever `status` string is stored, not invent new ones. The "Processing" slot from Figma is relabeled **"Pending"** everywhere (counter card + filter chip).
- Covers all 4 certificate types (`INDIGENCY`, `CLEARANCE`, `RESIDENCY`, `BARANGAY_CERT`) via `app_document_requests`. Barangay ID is excluded from the list data (separate tables); post-review decision: its "Track Request" button stays on the coming-soon placeholder rather than navigating here.
- No status-transition/admin endpoints, no request-detail screen, no server-side search/filter/pagination — all out of scope per the approved design (`docs/superpowers/specs/2026-07-03-my-requests-view-design.md`).
- Tapping a request card or the filter (tune) button shows a "Coming soon" `SnackBar` — no further action.
- Match the app's existing design tokens (`AppColors`, `AppTextStyles`, `flutter_screenutil` `.w`/`.h`/`.r` units) rather than the Figma export's raw Tailwind/hex values.

---

### Task 1: Backend `list_my_requests` endpoint

**Files:**
- Create: `backend/functions/smart_barangay_main/endpoints/my_requests.py`
- Modify: `backend/functions/smart_barangay_main/lambda_function.py:15,38-51` (import + route registration)
- Create: `backend/functions/smart_barangay_main/tests/test_endpoint_my_requests.py`

**Interfaces:**
- Produces: `my_requests.list_my_requests(cur, data, files, ts) -> dict` (Lambda-style response dict from `helpers.auth.ok`/`fail`), registered under action name `"list_my_requests"` in `lambda_function.ROUTES`. Response body shape on success: `{"status": True, "data": [{"application_number": str, "document_type": str, "status": str, "created_at": str}, ...]}`.

- [ ] **Step 1: Write the failing tests**

Create `backend/functions/smart_barangay_main/tests/test_endpoint_my_requests.py`:

```python
import json

from endpoints import my_requests


def test_list_returns_rows_across_all_document_types(cur):
    cur.queue([
        {"application_number": "CI1", "document_type": "INDIGENCY",
         "status": "PENDING", "created_at": "2026-06-09T10:00:00"},
        {"application_number": "BC1", "document_type": "CLEARANCE",
         "status": "PENDING", "created_at": "2026-06-08T09:00:00"},
    ])
    res = my_requests.list_my_requests(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])

    assert res["statusCode"] == 200
    assert body["status"] is True
    assert len(body["data"]) == 2
    assert body["data"][0]["application_number"] == "CI1"
    assert body["data"][1]["document_type"] == "CLEARANCE"

    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "WHERE user_id=%s" in sql
    assert "ORDER BY created_at DESC" in sql
    assert params == ("42",)


def test_list_unauthorized_without_user_id():
    from tests.conftest import FakeCursor
    cur = FakeCursor()
    res = my_requests.list_my_requests(cur, {}, [], "ts")
    assert res["statusCode"] == 401
    assert cur.executed == []


def test_list_returns_empty_list_when_no_requests(cur):
    cur.queue([])
    res = my_requests.list_my_requests(cur, {"_user_id": "7"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"] == []
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd backend/functions/smart_barangay_main && python -m pytest tests/test_endpoint_my_requests.py -v`
Expected: FAIL with `ModuleNotFoundError: No module named 'endpoints.my_requests'` (or `ImportError`).

- [ ] **Step 3: Implement the endpoint**

Create `backend/functions/smart_barangay_main/endpoints/my_requests.py`:

```python
import logging

from helpers.auth import ok, fail

logger = logging.getLogger(__name__)


def list_my_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_my_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT application_number, document_type, status, created_at "
            "FROM app_document_requests WHERE user_id=%s ORDER BY created_at DESC",
            (user_id,),
        )
        rows = cur.fetchall() or []
    except Exception:
        logger.exception("list_my_requests: query failed for user %s", user_id)
        raise

    logger.info("list_my_requests: returned %d row(s) for user %s", len(rows), user_id)
    return ok({"status": True, "data": rows})
```

Note: unlike the 4 existing per-type list endpoints, this one does not call `serialize_row` — the `FakeCursor.fetchall()` in tests returns plain dicts already, and in production `cur` is a real `DictCursor` whose datetime values need `.isoformat()`-style serialization for `json.dumps`. Match the existing per-type endpoints' behavior exactly: they also call `serialize_row` on each row. Add it now so production JSON-encoding of `created_at` (a `datetime`) doesn't break:

```python
import logging

from helpers.auth import ok, fail
from helpers.db import serialize_row

logger = logging.getLogger(__name__)


def list_my_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_my_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT application_number, document_type, status, created_at "
            "FROM app_document_requests WHERE user_id=%s ORDER BY created_at DESC",
            (user_id,),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception("list_my_requests: query failed for user %s", user_id)
        raise

    logger.info("list_my_requests: returned %d row(s) for user %s", len(rows), user_id)
    return ok({"status": True, "data": rows})
```

This is the final version of the file — use this one.

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd backend/functions/smart_barangay_main && python -m pytest tests/test_endpoint_my_requests.py -v`
Expected: 3 passed.

- [ ] **Step 5: Register the action in the Lambda router**

Modify `backend/functions/smart_barangay_main/lambda_function.py`:

Line 15, change:
```python
from endpoints import certificate_residency, certificate_indigency, certificate_barangay
```
to:
```python
from endpoints import certificate_residency, certificate_indigency, certificate_barangay
from endpoints import my_requests
```

In the `ROUTES` dict, after line 46 (`"list_certificate_barangay_requests": certificate_barangay.list_certificate_barangay_requests,`), add:
```python
    "list_my_requests": my_requests.list_my_requests,
```

- [ ] **Step 6: Verify the route registration imports cleanly**

Run: `cd backend/functions/smart_barangay_main && python -c "import lambda_function; assert 'list_my_requests' in lambda_function.ROUTES; print('OK')"`
Expected: `OK` (fails loudly with an `ImportError`/`KeyError` if the wiring is wrong).

- [ ] **Step 7: Run the full backend test suite**

Run: `cd backend/functions/smart_barangay_main && python -m pytest -v`
Expected: all tests pass (no regressions in the other endpoint test files).

- [ ] **Step 8: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/my_requests.py backend/functions/smart_barangay_main/lambda_function.py backend/functions/smart_barangay_main/tests/test_endpoint_my_requests.py
git commit -m "feat(backend): add unified list_my_requests endpoint"
```

---

### Task 2: `RequestSummary` entity

**Files:**
- Create: `lib/features/my_requests/domain/entities/request_summary.dart`
- Test: `test/my_requests_entity_test.dart`

**Interfaces:**
- Consumes: `AppDateField.format(DateTime)` from `lib/core/widgets/app_date_field.dart:25-28` (returns `MM/DD/YYYY`).
- Produces: `RequestSummary` class with fields `applicationNumber, documentType, status, createdAt` (all `String`), `RequestSummary.fromJson(Map<String, dynamic>)` factory, and getters `documentTypeLabel` (String), `displayDate` (String). Used by Task 4 (cubit), Task 5 (widgets).

- [ ] **Step 1: Write the failing test**

Create `test/my_requests_entity_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';

void main() {
  group('RequestSummary', () {
    test('fromJson maps backend fields', () {
      final r = RequestSummary.fromJson({
        'application_number': 'CI1',
        'document_type': 'INDIGENCY',
        'status': 'PENDING',
        'created_at': '2026-06-09T10:00:00',
      });

      expect(r.applicationNumber, 'CI1');
      expect(r.documentType, 'INDIGENCY');
      expect(r.status, 'PENDING');
      expect(r.createdAt, '2026-06-09T10:00:00');
    });

    test('fromJson defaults missing fields to empty string', () {
      final r = RequestSummary.fromJson(const {});
      expect(r.applicationNumber, '');
      expect(r.documentType, '');
      expect(r.status, '');
      expect(r.createdAt, '');
    });

    test('documentTypeLabel maps known backend codes to display labels', () {
      expect(RequestSummary.fromJson({'document_type': 'INDIGENCY'}).documentTypeLabel,
          'Certificate of Indigency');
      expect(RequestSummary.fromJson({'document_type': 'CLEARANCE'}).documentTypeLabel,
          'Barangay Clearance');
      expect(RequestSummary.fromJson({'document_type': 'RESIDENCY'}).documentTypeLabel,
          'Certificate of Residency');
      expect(RequestSummary.fromJson({'document_type': 'BARANGAY_CERT'}).documentTypeLabel,
          'Barangay Certification');
    });

    test('documentTypeLabel falls back to the raw value for unknown codes', () {
      expect(RequestSummary.fromJson({'document_type': 'SOMETHING_NEW'}).documentTypeLabel,
          'SOMETHING_NEW');
    });

    test('displayDate formats a valid ISO created_at as MM/DD/YYYY', () {
      final r = RequestSummary.fromJson(
          {'created_at': '2026-06-09T10:00:00'});
      expect(r.displayDate, '06/09/2026');
    });

    test('displayDate falls back to the raw string when unparsable', () {
      final r = RequestSummary.fromJson({'created_at': ''});
      expect(r.displayDate, '');
    });

    test('equatable equality is based on all four fields', () {
      final a = RequestSummary.fromJson({
        'application_number': 'CI1', 'document_type': 'INDIGENCY',
        'status': 'PENDING', 'created_at': '2026-06-09T10:00:00',
      });
      final b = RequestSummary.fromJson({
        'application_number': 'CI1', 'document_type': 'INDIGENCY',
        'status': 'PENDING', 'created_at': '2026-06-09T10:00:00',
      });
      expect(a, equals(b));
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/my_requests_entity_test.dart`
Expected: FAIL — cannot find `package:smart_barangay/features/my_requests/domain/entities/request_summary.dart`.

- [ ] **Step 3: Implement the entity**

Create `lib/features/my_requests/domain/entities/request_summary.dart`:

```dart
import 'package:equatable/equatable.dart';
import '../../../../core/widgets/app_date_field.dart';

/// A single row from the unified `list_my_requests` backend action, covering
/// all 4 certificate types stored in `app_document_requests`.
class RequestSummary extends Equatable {
  final String applicationNumber;
  final String documentType;
  final String status;
  final String createdAt;

  const RequestSummary({
    required this.applicationNumber,
    required this.documentType,
    required this.status,
    required this.createdAt,
  });

  factory RequestSummary.fromJson(Map<String, dynamic> json) {
    return RequestSummary(
      applicationNumber: (json['application_number'] ?? '').toString(),
      documentType: (json['document_type'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  String get documentTypeLabel {
    switch (documentType.toUpperCase()) {
      case 'INDIGENCY':
        return 'Certificate of Indigency';
      case 'CLEARANCE':
        return 'Barangay Clearance';
      case 'RESIDENCY':
        return 'Certificate of Residency';
      case 'BARANGAY_CERT':
        return 'Barangay Certification';
      default:
        return documentType;
    }
  }

  /// `created_at` arrives as an ISO 8601 string (backend `serialize_row`
  /// calls `.isoformat()` on the datetime). Falls back to the raw string if
  /// it can't be parsed (e.g. empty).
  String get displayDate {
    final parsed = DateTime.tryParse(createdAt);
    return parsed != null ? AppDateField.format(parsed) : createdAt;
  }

  @override
  List<Object?> get props => [applicationNumber, documentType, status, createdAt];
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/my_requests_entity_test.dart`
Expected: All tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/my_requests/domain/entities/request_summary.dart test/my_requests_entity_test.dart
git commit -m "feat(my_requests): add RequestSummary entity"
```

---

### Task 3: `MyRequestsRemoteDataSource`

**Files:**
- Create: `lib/features/my_requests/data/datasources/my_requests_remote_datasource.dart`
- Test: covered inline in Task 4's cubit test via a fake implementation (matches the existing `DashboardRemoteDataSource` pattern in `test/dashboard_test.dart:13-29`, which has no separate datasource test file of its own — the cubit test is the datasource's only consumer-facing test).

**Interfaces:**
- Consumes: `ApiClient.postMultipart(String path, {required String endpoint, required Map<String, dynamic> fields, String? dbName}) -> Future<Map<String, dynamic>>` from `lib/core/network/api_client.dart:105-155`; `AppConfig.postPath`, `AppConfig.dbName` from `lib/config/app_config.dart:52-53`.
- Produces: `MyRequestsRemoteDataSource(ApiClient apiClient)` with `Future<Map<String, dynamic>> listMyRequests()`. Consumed by Task 4's `MyRequestsCubit`.

- [ ] **Step 1: Implement the datasource**

Create `lib/features/my_requests/data/datasources/my_requests_remote_datasource.dart`:

```dart
import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class MyRequestsRemoteDataSource {
  final ApiClient _apiClient;

  MyRequestsRemoteDataSource(this._apiClient);

  /// Fetch every certificate-type request for the logged-in resident
  /// (backend `list_my_requests`). The JWT is attached automatically by
  /// ApiClient's interceptor.
  Future<Map<String, dynamic>> listMyRequests() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'list_my_requests',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze lib/features/my_requests/data/datasources/my_requests_remote_datasource.dart`
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/features/my_requests/data/datasources/my_requests_remote_datasource.dart
git commit -m "feat(my_requests): add MyRequestsRemoteDataSource"
```

---

### Task 4: `MyRequestsState` + `MyRequestsCubit`

**Files:**
- Create: `lib/features/my_requests/presentation/cubit/my_requests_state.dart`
- Create: `lib/features/my_requests/presentation/cubit/my_requests_cubit.dart`
- Test: `test/my_requests_cubit_test.dart`

**Interfaces:**
- Consumes: `RequestSummary` (Task 2), `MyRequestsRemoteDataSource.listMyRequests()` (Task 3).
- Produces:
  - `enum MyRequestsStatus { initial, loading, loaded, error }`
  - `const List<String> kRequestStatusFilters = ['All', 'Completed', 'Pending', 'Scheduled', 'Rejected']`
  - `MyRequestsState` with fields `status, requests (List<RequestSummary>), searchQuery (String), selectedFilter (String, default 'All')`; getters `completedCount, pendingCount, scheduledCount, rejectedCount (int)` and `filteredRequests (List<RequestSummary>)`; `copyWith(...)`.
  - `MyRequestsCubit(MyRequestsRemoteDataSource remote)` with `Future<void> loadRequests()`, `void search(String query)`, `void selectFilter(String filter)`.
  - Consumed by Task 5 (widgets) and Task 6 (view).

- [ ] **Step 1: Write the failing tests**

Create `test/my_requests_cubit_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import 'package:smart_barangay/features/my_requests/presentation/cubit/my_requests_cubit.dart';
import 'package:smart_barangay/features/my_requests/presentation/cubit/my_requests_state.dart';

class _FakeMyRequestsRemoteDataSource implements MyRequestsRemoteDataSource {
  final Map<String, dynamic> response;
  final Object? error;

  _FakeMyRequestsRemoteDataSource({this.response = const {}, this.error});

  @override
  Future<Map<String, dynamic>> listMyRequests() async {
    if (error != null) throw error!;
    return response;
  }
}

Map<String, dynamic> _row({
  String appNo = 'CI1',
  String docType = 'INDIGENCY',
  String status = 'PENDING',
  String createdAt = '2026-06-09T10:00:00',
}) =>
    {
      'application_number': appNo,
      'document_type': docType,
      'status': status,
      'created_at': createdAt,
    };

void main() {
  group('MyRequestsCubit', () {
    test('loadRequests emits loaded state with mapped requests', () async {
      final cubit = MyRequestsCubit(_FakeMyRequestsRemoteDataSource(response: {
        'status': true,
        'data': [
          _row(appNo: 'CI1', docType: 'INDIGENCY', status: 'PENDING'),
          _row(appNo: 'BC1', docType: 'CLEARANCE', status: 'COMPLETED'),
        ],
      }));

      await cubit.loadRequests();

      expect(cubit.state.status, MyRequestsStatus.loaded);
      expect(cubit.state.requests.length, 2);
      expect(cubit.state.pendingCount, 1);
      expect(cubit.state.completedCount, 1);
      expect(cubit.state.scheduledCount, 0);
      expect(cubit.state.rejectedCount, 0);

      await cubit.close();
    });

    test('loadRequests emits error state on backend status:false', () async {
      final cubit = MyRequestsCubit(
          _FakeMyRequestsRemoteDataSource(response: {'status': false}));

      await cubit.loadRequests();

      expect(cubit.state.status, MyRequestsStatus.error);
      await cubit.close();
    });

    test('loadRequests emits error state when the call throws', () async {
      final cubit = MyRequestsCubit(
          _FakeMyRequestsRemoteDataSource(error: Exception('network down')));

      await cubit.loadRequests();

      expect(cubit.state.status, MyRequestsStatus.error);
      await cubit.close();
    });

    test('selectFilter narrows filteredRequests by status', () async {
      final cubit = MyRequestsCubit(_FakeMyRequestsRemoteDataSource(response: {
        'status': true,
        'data': [
          _row(appNo: 'CI1', status: 'PENDING'),
          _row(appNo: 'BC1', status: 'COMPLETED'),
        ],
      }));
      await cubit.loadRequests();

      cubit.selectFilter('Completed');

      expect(cubit.state.selectedFilter, 'Completed');
      expect(cubit.state.filteredRequests.length, 1);
      expect(cubit.state.filteredRequests.first.applicationNumber, 'BC1');

      await cubit.close();
    });

    test('search narrows filteredRequests by document type label or tracking number',
        () async {
      final cubit = MyRequestsCubit(_FakeMyRequestsRemoteDataSource(response: {
        'status': true,
        'data': [
          _row(appNo: 'CI1', docType: 'INDIGENCY'),
          _row(appNo: 'BC1', docType: 'CLEARANCE'),
        ],
      }));
      await cubit.loadRequests();

      cubit.search('clearance');

      expect(cubit.state.filteredRequests.length, 1);
      expect(cubit.state.filteredRequests.first.applicationNumber, 'BC1');

      cubit.search('CI1');
      expect(cubit.state.filteredRequests.length, 1);
      expect(cubit.state.filteredRequests.first.applicationNumber, 'CI1');

      await cubit.close();
    });

    test('search and filter combine (both must match)', () async {
      final cubit = MyRequestsCubit(_FakeMyRequestsRemoteDataSource(response: {
        'status': true,
        'data': [
          _row(appNo: 'CI1', docType: 'INDIGENCY', status: 'PENDING'),
          _row(appNo: 'CI2', docType: 'INDIGENCY', status: 'COMPLETED'),
        ],
      }));
      await cubit.loadRequests();

      cubit.selectFilter('Completed');
      cubit.search('indigency');

      expect(cubit.state.filteredRequests.length, 1);
      expect(cubit.state.filteredRequests.first.applicationNumber, 'CI2');

      await cubit.close();
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/my_requests_cubit_test.dart`
Expected: FAIL — cannot find `my_requests_cubit.dart` / `my_requests_state.dart`.

- [ ] **Step 3: Implement the state**

Create `lib/features/my_requests/presentation/cubit/my_requests_state.dart`:

```dart
import 'package:equatable/equatable.dart';
import '../../domain/entities/request_summary.dart';

enum MyRequestsStatus { initial, loading, loaded, error }

/// Fixed filter-chip order shown under the search bar. "Pending" replaces
/// the Figma design's "Processing" slot — it's the only status that occurs
/// in real data today (no admin flow transitions status yet).
const List<String> kRequestStatusFilters = [
  'All',
  'Completed',
  'Pending',
  'Scheduled',
  'Rejected',
];

class MyRequestsState extends Equatable {
  final MyRequestsStatus status;
  final List<RequestSummary> requests;
  final String searchQuery;
  final String selectedFilter;

  const MyRequestsState({
    this.status = MyRequestsStatus.initial,
    this.requests = const [],
    this.searchQuery = '',
    this.selectedFilter = 'All',
  });

  int _countFor(String statusKey) => requests
      .where((r) => r.status.toUpperCase() == statusKey.toUpperCase())
      .length;

  int get completedCount => _countFor('COMPLETED');
  int get pendingCount => _countFor('PENDING');
  int get scheduledCount => _countFor('SCHEDULED');
  int get rejectedCount => _countFor('REJECTED');

  List<RequestSummary> get filteredRequests {
    final query = searchQuery.trim().toLowerCase();
    return requests.where((r) {
      final matchesFilter = selectedFilter == 'All' ||
          r.status.toUpperCase() == selectedFilter.toUpperCase();
      final matchesQuery = query.isEmpty ||
          r.documentTypeLabel.toLowerCase().contains(query) ||
          r.applicationNumber.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  MyRequestsState copyWith({
    MyRequestsStatus? status,
    List<RequestSummary>? requests,
    String? searchQuery,
    String? selectedFilter,
  }) {
    return MyRequestsState(
      status: status ?? this.status,
      requests: requests ?? this.requests,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedFilter: selectedFilter ?? this.selectedFilter,
    );
  }

  @override
  List<Object?> get props => [status, requests, searchQuery, selectedFilter];
}
```

- [ ] **Step 4: Implement the cubit**

Create `lib/features/my_requests/presentation/cubit/my_requests_cubit.dart`:

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/my_requests_remote_datasource.dart';
import '../../domain/entities/request_summary.dart';
import 'my_requests_state.dart';

/// Drives the My Requests screen. Loads the full list once; search and
/// status-filtering are applied client-side over the cached `requests` list
/// (see `MyRequestsState.filteredRequests`) rather than re-fetching.
class MyRequestsCubit extends Cubit<MyRequestsState> {
  final MyRequestsRemoteDataSource _remote;

  MyRequestsCubit(this._remote) : super(const MyRequestsState());

  Future<void> loadRequests() async {
    emit(state.copyWith(status: MyRequestsStatus.loading));
    try {
      final res = await _remote.listMyRequests();
      if (res['status'] == true) {
        final rows = ((res['data'] as List?) ?? [])
            .map((e) => RequestSummary.fromJson(e as Map<String, dynamic>))
            .toList();
        emit(state.copyWith(status: MyRequestsStatus.loaded, requests: rows));
      } else {
        emit(state.copyWith(status: MyRequestsStatus.error));
      }
    } catch (_) {
      emit(state.copyWith(status: MyRequestsStatus.error));
    }
  }

  void search(String query) => emit(state.copyWith(searchQuery: query));

  void selectFilter(String filter) =>
      emit(state.copyWith(selectedFilter: filter));
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `flutter test test/my_requests_cubit_test.dart`
Expected: All tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/features/my_requests/presentation/cubit/my_requests_state.dart lib/features/my_requests/presentation/cubit/my_requests_cubit.dart test/my_requests_cubit_test.dart
git commit -m "feat(my_requests): add MyRequestsCubit with client-side search/filter"
```

---

### Task 5: Design tokens + presentation widgets

**Files:**
- Modify: `lib/config/theme/app_colors.dart:39-47` (add `cardRed`/`cardRedLabel` tokens)
- Create: `lib/features/my_requests/presentation/widgets/status_summary_grid.dart`
- Create: `lib/features/my_requests/presentation/widgets/status_filter_chips.dart`
- Create: `lib/features/my_requests/presentation/widgets/request_list_item.dart`
- Test: `test/my_requests_widgets_test.dart`

**Interfaces:**
- Consumes: `RequestSummary` (Task 2), `kRequestStatusFilters` (Task 4), `AppColors`/`AppTextStyles` (`lib/config/theme/`).
- Produces:
  - `StatusSummaryGrid({completedCount, pendingCount, scheduledCount, rejectedCount})` (all `required int`)
  - `StatusFilterChips({required String selected, required ValueChanged<String> onSelected})`
  - `RequestListItem({required RequestSummary request, required VoidCallback onTap})`
  - Consumed by Task 6's `MyRequestsView`.

- [ ] **Step 1: Add the missing red card tint to `AppColors`**

Modify `lib/config/theme/app_colors.dart`, after line 47 (`static const Color cardGreenLabel = Color(0xFF3C8A56);`), add:

```dart
  static const Color cardRed = Color(0xFFFFD8D8);
  static const Color cardRedLabel = Color(0xFF866060);
```

- [ ] **Step 2: Write the failing widget tests**

Create `test/my_requests_widgets_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/domain/entities/request_summary.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/request_list_item.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/status_filter_chips.dart';
import 'package:smart_barangay/features/my_requests/presentation/widgets/status_summary_grid.dart';

Widget _harness(Widget child) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  group('StatusSummaryGrid', () {
    testWidgets('renders all 4 counts and labels', (tester) async {
      await tester.pumpWidget(_harness(const StatusSummaryGrid(
        completedCount: 3,
        pendingCount: 5,
        scheduledCount: 1,
        rejectedCount: 2,
      )));

      expect(find.text('3'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
    });
  });

  group('StatusFilterChips', () {
    testWidgets('renders every filter and reports taps', (tester) async {
      String? tapped;
      await tester.pumpWidget(_harness(StatusFilterChips(
        selected: 'All',
        onSelected: (f) => tapped = f,
      )));

      for (final label in const [
        'All',
        'Completed',
        'Pending',
        'Scheduled',
        'Rejected'
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Completed'));
      expect(tapped, 'Completed');
    });
  });

  group('RequestListItem', () {
    testWidgets('renders document label, tracking number, status and date',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(_harness(RequestListItem(
        request: RequestSummary.fromJson({
          'application_number': 'BC-0009878',
          'document_type': 'CLEARANCE',
          'status': 'SCHEDULED',
          'created_at': '2026-06-09T10:00:00',
        }),
        onTap: () => tapped = true,
      )));

      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('06/09/2026'), findsOneWidget);

      await tester.tap(find.byType(RequestListItem));
      expect(tapped, isTrue);
    });
  });
}
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `flutter test test/my_requests_widgets_test.dart`
Expected: FAIL — cannot find the 3 widget files.

- [ ] **Step 4: Implement `StatusSummaryGrid`**

Create `lib/features/my_requests/presentation/widgets/status_summary_grid.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// The 2x2 status-count grid at the top of the My Requests screen. "Pending"
/// takes the Figma design's "Processing" slot — see MyRequestsState docs.
class StatusSummaryGrid extends StatelessWidget {
  final int completedCount;
  final int pendingCount;
  final int scheduledCount;
  final int rejectedCount;

  const StatusSummaryGrid({
    super.key,
    required this.completedCount,
    required this.pendingCount,
    required this.scheduledCount,
    required this.rejectedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _card('Completed', completedCount, AppColors.cardGreen,
                  Icons.check_circle_outline),
            ),
            SizedBox(width: 7.w),
            Expanded(
              child: _card('Pending', pendingCount, AppColors.cardBlue,
                  Icons.hourglass_empty),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            Expanded(
              child: _card('Scheduled', scheduledCount, AppColors.cardPeach,
                  Icons.calendar_today_outlined),
            ),
            SizedBox(width: 7.w),
            Expanded(
              child: _card('Rejected', rejectedCount, AppColors.cardRed,
                  Icons.thumb_down_outlined),
            ),
          ],
        ),
      ],
    );
  }

  Widget _card(String label, int count, Color bg, IconData icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 19.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count',
                    style:
                        AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 13.h),
                Text(label, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          Icon(icon, size: 28.w, color: AppColors.grey700),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Implement `StatusFilterChips`**

Create `lib/features/my_requests/presentation/widgets/status_filter_chips.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../cubit/my_requests_state.dart';

class StatusFilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const StatusFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kRequestStatusFilters.map((filter) {
          final isActive = filter == selected;
          return Padding(
            padding: EdgeInsets.only(right: 6.w),
            child: GestureDetector(
              onTap: () => onSelected(filter),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accent : Colors.transparent,
                  border:
                      isActive ? null : Border.all(color: AppColors.grey400),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Text(
                  filter,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isActive ? AppColors.white : AppColors.grey400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
```

- [ ] **Step 6: Implement `RequestListItem`**

Create `lib/features/my_requests/presentation/widgets/request_list_item.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/request_summary.dart';

class RequestListItem extends StatelessWidget {
  final RequestSummary request;
  final VoidCallback onTap;

  const RequestListItem({
    super.key,
    required this.request,
    required this.onTap,
  });

  ({Color bg, Color label, IconData icon}) get _typeStyle =>
      switch (request.documentType.toUpperCase()) {
        'CLEARANCE' => (
            bg: AppColors.cardPeach,
            label: AppColors.cardPeachLabel,
            icon: Icons.badge_outlined,
          ),
        'RESIDENCY' => (
            bg: AppColors.cardBlue,
            label: AppColors.cardBlueLabel,
            icon: Icons.home_outlined,
          ),
        'INDIGENCY' => (
            bg: AppColors.cardPink,
            label: AppColors.cardPinkLabel,
            icon: Icons.volunteer_activism_outlined,
          ),
        'BARANGAY_CERT' => (
            bg: AppColors.cardGreen,
            label: AppColors.cardGreenLabel,
            icon: Icons.description_outlined,
          ),
        _ => (
            bg: AppColors.grey200,
            label: AppColors.grey600,
            icon: Icons.description_outlined,
          ),
      };

  ({Color bg, Color border, Color label}) get _statusStyle =>
      switch (request.status.toUpperCase()) {
        'COMPLETED' => (
            bg: AppColors.cardGreen,
            border: AppColors.cardGreenLabel,
            label: AppColors.cardGreenLabel,
          ),
        'SCHEDULED' => (
            bg: AppColors.cardPeach,
            border: AppColors.cardPeachLabel,
            label: AppColors.cardPeachLabel,
          ),
        'REJECTED' => (
            bg: AppColors.cardRed,
            border: AppColors.cardRedLabel,
            label: AppColors.cardRedLabel,
          ),
        _ => (
            bg: AppColors.cardBlue,
            border: AppColors.cardBlueLabel,
            label: AppColors.cardBlueLabel,
          ),
      };

  String get _statusLabel {
    switch (request.status.toUpperCase()) {
      case 'COMPLETED':
        return 'Completed';
      case 'SCHEDULED':
        return 'Scheduled';
      case 'REJECTED':
        return 'Rejected';
      case 'PENDING':
        return 'Pending';
      default:
        return request.status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = _typeStyle;
    final statusStyle = _statusStyle;
    final radius = BorderRadius.circular(12.r);
    return Material(
      color: AppColors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 10.h),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppColors.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 31.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: type.bg,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                alignment: Alignment.center,
                child: Icon(type.icon, size: 18.w, color: type.label),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.documentTypeLabel,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.black, fontSize: 12),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      request.applicationNumber,
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.grey600, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: statusStyle.bg,
                      border: Border.all(color: statusStyle.border),
                      borderRadius: BorderRadius.circular(15.r),
                    ),
                    child: Text(
                      _statusLabel,
                      style: AppTextStyles.caption
                          .copyWith(color: statusStyle.label, fontSize: 7),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    request.displayDate,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.grey600, fontSize: 7),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: Run tests to verify they pass**

Run: `flutter test test/my_requests_widgets_test.dart`
Expected: All tests pass.

- [ ] **Step 8: Commit**

```bash
git add lib/config/theme/app_colors.dart lib/features/my_requests/presentation/widgets/ test/my_requests_widgets_test.dart
git commit -m "feat(my_requests): add status grid, filter chips, and list item widgets"
```

---

### Task 6: `MyRequestsView`

**Files:**
- Create: `lib/features/my_requests/presentation/views/my_requests_view.dart`
- Test: `test/my_requests_view_test.dart`

**Interfaces:**
- Consumes: `MyRequestsCubit`/`MyRequestsState` (Task 4), `StatusSummaryGrid`/`StatusFilterChips`/`RequestListItem` (Task 5), `AppDrawer` (`lib/core/widgets/app_drawer.dart`), `RoutePaths` (`lib/config/routes/route_paths.dart` — extended in Task 7).
- Produces: `MyRequestsView` (`StatelessWidget`, no constructor params — reads `MyRequestsCubit` via `BlocProvider` from the router, matching `DashboardView`'s pattern). Consumed by Task 7's route registration.

- [ ] **Step 1: Write the failing widget test**

Create `test/my_requests_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_barangay/features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import 'package:smart_barangay/features/my_requests/presentation/cubit/my_requests_cubit.dart';
import 'package:smart_barangay/features/my_requests/presentation/views/my_requests_view.dart';

class _FakeMyRequestsRemoteDataSource implements MyRequestsRemoteDataSource {
  @override
  Future<Map<String, dynamic>> listMyRequests() async => {
        'status': true,
        'data': [
          {
            'application_number': 'BC-0009878',
            'document_type': 'CLEARANCE',
            'status': 'SCHEDULED',
            'created_at': '2026-06-09T10:00:00',
          },
          {
            'application_number': 'CI-0001111',
            'document_type': 'INDIGENCY',
            'status': 'PENDING',
            'created_at': '2026-06-08T10:00:00',
          },
        ],
      };
}

Widget _harness() => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(
        home: BlocProvider(
          create: (_) =>
              MyRequestsCubit(_FakeMyRequestsRemoteDataSource())..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
    );

void main() {
  group('MyRequestsView', () {
    testWidgets('renders header, counters, and both requests', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Barangay Clearance'), findsOneWidget);
      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('Certificate of Indigency'), findsOneWidget);
      expect(find.text('CI-0001111'), findsOneWidget);
    });

    testWidgets('filter chip narrows the visible list', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.text('Scheduled'));
      await tester.pump();

      expect(find.text('BC-0009878'), findsOneWidget);
      expect(find.text('CI-0001111'), findsNothing);
    });

    testWidgets('search field narrows the visible list', (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'indigency');
      await tester.pump();

      expect(find.text('CI-0001111'), findsOneWidget);
      expect(find.text('BC-0009878'), findsNothing);
    });

    testWidgets('tapping a request card shows a coming-soon snackbar',
        (tester) async {
      await tester.pumpWidget(_harness());
      await tester.pump();

      await tester.tap(find.text('BC-0009878'));
      await tester.pump();

      expect(find.text('Coming soon'), findsOneWidget);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/my_requests_view_test.dart`
Expected: FAIL — cannot find `lib/features/my_requests/presentation/views/my_requests_view.dart`.

- [ ] **Step 3: Implement the view**

Create `lib/features/my_requests/presentation/views/my_requests_view.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../cubit/my_requests_cubit.dart';
import '../cubit/my_requests_state.dart';
import '../widgets/request_list_item.dart';
import '../widgets/status_filter_chips.dart';
import '../widgets/status_summary_grid.dart';

class MyRequestsView extends StatelessWidget {
  const MyRequestsView({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Coming soon')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      endDrawer: const AppDrawer(
        userName: '',
        currentRoute: RoutePaths.myRequests,
      ),
      body: SafeArea(
        child: BlocBuilder<MyRequestsCubit, MyRequestsState>(
          builder: (context, state) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Icon(Icons.arrow_back_ios_new,
                            size: 20.w, color: AppColors.black),
                      ),
                      SizedBox(width: 8.w),
                      Text('My Requests', style: AppTextStyles.h4),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Scaffold.of(context).openEndDrawer(),
                        child: Container(
                          width: 48.w,
                          height: 48.w,
                          decoration: const BoxDecoration(
                            color: AppColors.grey100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.menu, color: AppColors.grey700),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                if (state.status == MyRequestsStatus.loading ||
                    state.status == MyRequestsStatus.initial)
                  const Expanded(
                      child: Center(child: CircularProgressIndicator()))
                else if (state.status == MyRequestsStatus.error)
                  Expanded(
                    child: Center(
                      child: Text(
                        "Couldn't load your requests. Pull to refresh soon.",
                        style: AppTextStyles.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusSummaryGrid(
                            completedCount: state.completedCount,
                            pendingCount: state.pendingCount,
                            scheduledCount: state.scheduledCount,
                            rejectedCount: state.rejectedCount,
                          ),
                          SizedBox(height: 16.h),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  onChanged: (v) => context
                                      .read<MyRequestsCubit>()
                                      .search(v),
                                  decoration: InputDecoration(
                                    hintText: 'Search records...',
                                    prefixIcon: const Icon(Icons.search),
                                    contentPadding: EdgeInsets.symmetric(
                                        vertical: 14.h, horizontal: 17.w),
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(32.r),
                                      borderSide: const BorderSide(
                                          color: AppColors.grey400),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              GestureDetector(
                                onTap: () => _comingSoon(context),
                                child: Container(
                                  width: 41.w,
                                  height: 41.w,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.tune,
                                      color: AppColors.white),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),
                          StatusFilterChips(
                            selected: state.selectedFilter,
                            onSelected: (f) => context
                                .read<MyRequestsCubit>()
                                .selectFilter(f),
                          ),
                          SizedBox(height: 12.h),
                          Text(state.selectedFilter, style: AppTextStyles.h4),
                          SizedBox(height: 9.h),
                          if (state.filteredRequests.isEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 24.h),
                              child: Text('No requests found.',
                                  style: AppTextStyles.bodyMedium),
                            )
                          else
                            ...state.filteredRequests.map(
                              (r) => Padding(
                                padding: EdgeInsets.only(bottom: 9.h),
                                child: RequestListItem(
                                  request: r,
                                  onTap: () => _comingSoon(context),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/my_requests_view_test.dart`
Expected: All tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/my_requests/presentation/views/my_requests_view.dart test/my_requests_view_test.dart
git commit -m "feat(my_requests): add MyRequestsView screen"
```

---

### Task 7: Routing wiring

**Files:**
- Modify: `lib/config/routes/route_paths.dart:27` (add `myRequests` after `barangayCertificationSuccess`)
- Modify: `lib/config/routes/route_names.dart:27` (add `myRequests` after `barangayCertificationSuccess`)
- Modify: `lib/config/routes/app_router.dart:53,272` (add import + `GoRoute`)

**Interfaces:**
- Consumes: `MyRequestsView` (Task 6), `MyRequestsCubit` + `MyRequestsRemoteDataSource` (Tasks 3-4), `ApiClient` (`lib/core/network/api_client.dart`).
- Produces: `RoutePaths.myRequests = '/my-requests'`, `RouteNames.myRequests = 'my-requests'`, a registered `GoRoute`. Consumed by Task 8's navigation repointing.

- [ ] **Step 1: Add the route path constant**

Modify `lib/config/routes/route_paths.dart`, after line 27 (`static const String barangayCertificationSuccess = '/barangay-certification/success';`), add:

```dart
  static const String myRequests = '/my-requests';
```

- [ ] **Step 2: Add the route name constant**

Modify `lib/config/routes/route_names.dart`, after line 27 (`static const String barangayCertificationSuccess = 'barangay-certification-success';`), add:

```dart
  static const String myRequests = 'my-requests';
```

- [ ] **Step 3: Import the new feature's files in the router**

Modify `lib/config/routes/app_router.dart`, after line 53 (`import '../../features/barangay_certification/presentation/views/certification_success_view.dart';`), add:

```dart
import '../../features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import '../../features/my_requests/presentation/cubit/my_requests_cubit.dart';
import '../../features/my_requests/presentation/views/my_requests_view.dart';
```

- [ ] **Step 4: Register the `GoRoute`**

Modify `lib/config/routes/app_router.dart`. Find the existing `comingSoon` route (originally at lines 265-272):

```dart
      GoRoute(
        path: RoutePaths.comingSoon,
        name: RouteNames.comingSoon,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _PlaceholderScreen(title: extra?['title'] ?? 'Coming Soon');
        },
      ),
```

Immediately after it, add:

```dart
      GoRoute(
        path: RoutePaths.myRequests,
        name: RouteNames.myRequests,
        builder: (context, state) => BlocProvider(
          create: (_) => MyRequestsCubit(
            MyRequestsRemoteDataSource(ApiClient()),
          )..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
```

- [ ] **Step 5: Verify the app still builds**

Run: `flutter analyze lib/config/routes/app_router.dart`
Expected: `No issues found!`

- [ ] **Step 6: Run the full Flutter test suite**

Run: `flutter test`
Expected: All tests pass (no regressions from the new imports/route).

- [ ] **Step 7: Commit**

```bash
git add lib/config/routes/route_paths.dart lib/config/routes/route_names.dart lib/config/routes/app_router.dart
git commit -m "feat(my_requests): register /my-requests route"
```

---

### Task 8: Repoint navigation entry points

**Files:**
- Modify: `lib/core/widgets/app_drawer.dart:114-119`
- Modify: `lib/features/certificate_indigency/presentation/views/indigency_success_view.dart:194-199`
- Modify: `lib/features/clearance/presentation/views/clearance_success_view.dart:194-199` (same line range as indigency, verify before editing)
- Modify: `lib/features/certificate_residency/presentation/views/residency_success_view.dart:194-199` (same line range, verify before editing)
- Modify: `lib/features/barangay_certification/presentation/views/certification_success_view.dart:194-199` (same line range, verify before editing)
- Modify: `lib/features/barangay_id/presentation/views/barangay_id_success_view.dart:196-201` (verify exact line range before editing — it may differ slightly from the certificate views)
- Test: extend `test/dashboard_test.dart` is NOT touched (drawer isn't exercised there); manual verification steps below since these are one-line navigation swaps with no existing test coverage of the "Track Request" buttons.

**Interfaces:**
- Consumes: `RoutePaths.myRequests` (Task 7).
- Produces: no new interfaces — this task only changes what a `GestureDetector.onTap`/`onTap` callback pushes.

- [ ] **Step 1: Repoint the drawer's "My Requests" tile**

Modify `lib/core/widgets/app_drawer.dart`. Change (lines 114-119):

```dart
            _tile(
              context,
              icon: Icons.description_outlined,
              label: 'My Requests',
              onTap: () => _openComingSoon(context, 'My Requests'),
            ),
```

to:

```dart
            _tile(
              context,
              icon: Icons.description_outlined,
              label: 'My Requests',
              active: currentRoute == RoutePaths.myRequests,
              onTap: () => context.push(RoutePaths.myRequests),
            ),
```

- [ ] **Step 2: Repoint the 4 certificate success views' "Track Request" button**

For each of these 4 files:
- `lib/features/certificate_indigency/presentation/views/indigency_success_view.dart`
- `lib/features/clearance/presentation/views/clearance_success_view.dart`
- `lib/features/certificate_residency/presentation/views/residency_success_view.dart`
- `lib/features/barangay_certification/presentation/views/certification_success_view.dart`

Find the `_trackButton` method's `onTap`:

```dart
  Widget _trackButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
        RoutePaths.comingSoon,
        extra: {'title': 'Track Request'},
      ),
```

Change the `onTap` to:

```dart
  Widget _trackButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(RoutePaths.myRequests),
```

(Leave the rest of the method — the `Container`/`Text('Track Request', ...)` body — unchanged.)

- [ ] **Step 3: Repoint the Barangay ID success view's "Track Request" button**

Modify `lib/features/barangay_id/presentation/views/barangay_id_success_view.dart`. First read lines 190-215 to confirm the exact current text (its line numbers were reported as 196-201, slightly offset from the certificate views), then apply the same change as Step 2: replace the `context.push(RoutePaths.comingSoon, extra: {'title': 'Track Request'})` call with `context.push(RoutePaths.myRequests)`, leaving the rest of `_trackButton` untouched.

- [ ] **Step 4: Verify no remaining "Track Request" references to the coming-soon placeholder**

Run: `grep -rn "extra: {'title': 'Track Request'}" lib/`
Expected: no output (all 5 files updated).

- [ ] **Step 5: Run static analysis and the full test suite**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: All tests pass.

- [ ] **Step 6: Manual verification (no automated coverage for these navigation taps)**

Run: `flutter run` (on a simulator/device), then:
1. Open the app drawer → tap "My Requests" → confirm the new screen opens (not the "Coming Soon" placeholder).
2. Submit any certificate request through to its success screen → tap "Track Request" → confirm it opens the My Requests screen.
3. On the My Requests screen, confirm the status counters, search box, filter chips, and request cards render and that tapping a card or the filter (tune) button shows the "Coming soon" snackbar.

- [ ] **Step 7: Commit**

```bash
git add lib/core/widgets/app_drawer.dart lib/features/certificate_indigency/presentation/views/indigency_success_view.dart lib/features/clearance/presentation/views/clearance_success_view.dart lib/features/certificate_residency/presentation/views/residency_success_view.dart lib/features/barangay_certification/presentation/views/certification_success_view.dart lib/features/barangay_id/presentation/views/barangay_id_success_view.dart
git commit -m "feat(my_requests): repoint navigation entry points to the real screen"
```
