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
