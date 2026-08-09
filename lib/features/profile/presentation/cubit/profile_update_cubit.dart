import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/profile_remote_datasource.dart';
import 'profile_update_state.dart';

/// Drives the Edit Profile flow: submitting resident-requested field changes
/// (held for admin review) and loading the resident's past requests.
class ProfileUpdateCubit extends Cubit<ProfileUpdateState> {
  final ProfileRemoteDataSource _remote;

  ProfileUpdateCubit(this._remote) : super(const ProfileUpdateState());

  /// Submit [updates] — a list of `{field_name, requested_value}` maps — for
  /// admin review. Emits [ProfileUpdateStatus.submitted] with the accepted
  /// count on success, or [ProfileUpdateStatus.error] with a message.
  Future<void> submitUpdates(List<Map<String, String>> updates) async {
    if (updates.isEmpty) return;
    emit(state.copyWith(status: ProfileUpdateStatus.submitting));
    try {
      final res = await _remote.requestProfileUpdate(updates: updates);
      if (res['status'] == true) {
        emit(state.copyWith(
          status: ProfileUpdateStatus.submitted,
          submittedCount: (res['count'] as num?)?.toInt() ?? updates.length,
        ));
      } else {
        emit(state.copyWith(
          status: ProfileUpdateStatus.error,
          errorMessage:
              res['message']?.toString() ?? 'Failed to submit your request.',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: ProfileUpdateStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  /// Load the resident's own update requests, newest first.
  Future<void> loadRequests() async {
    emit(state.copyWith(status: ProfileUpdateStatus.loadingRequests));
    try {
      final res = await _remote.getProfileUpdateRequests();
      if (res['status'] == true) {
        final list = (res['requests'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            <Map<String, dynamic>>[];
        emit(state.copyWith(
          status: ProfileUpdateStatus.requestsLoaded,
          requests: list,
        ));
      } else {
        emit(state.copyWith(
          status: ProfileUpdateStatus.error,
          errorMessage:
              res['message']?.toString() ?? 'Failed to load your requests.',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: ProfileUpdateStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
}
