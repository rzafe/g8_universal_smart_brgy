import 'package:equatable/equatable.dart';

enum ProfileUpdateStatus {
  initial,
  submitting,
  submitted,
  loadingRequests,
  requestsLoaded,
  error,
}

/// State for the Edit Profile feature (submitting change requests + listing
/// their review status). Kept separate from [ProfileState] so the read-only
/// profile screen and the edit flow don't share mutable state.
class ProfileUpdateState extends Equatable {
  final ProfileUpdateStatus status;

  /// How many field changes were accepted by the last successful submit.
  final int submittedCount;

  /// The resident's past update requests, newest first.
  final List<Map<String, dynamic>> requests;

  final String? errorMessage;

  const ProfileUpdateState({
    this.status = ProfileUpdateStatus.initial,
    this.submittedCount = 0,
    this.requests = const [],
    this.errorMessage,
  });

  ProfileUpdateState copyWith({
    ProfileUpdateStatus? status,
    int? submittedCount,
    List<Map<String, dynamic>>? requests,
    String? errorMessage,
  }) {
    return ProfileUpdateState(
      status: status ?? this.status,
      submittedCount: submittedCount ?? this.submittedCount,
      requests: requests ?? this.requests,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, submittedCount, requests, errorMessage];
}
