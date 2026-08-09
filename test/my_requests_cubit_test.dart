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
