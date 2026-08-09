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
