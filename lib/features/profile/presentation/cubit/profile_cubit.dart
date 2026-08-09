import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/secure_storage.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../domain/entities/profile.dart';
import 'profile_state.dart';

/// Loads the resident's profile from the backend `get_user` endpoint, falling
/// back to the profile cached at login / sign-up when offline.
class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRemoteDataSource _remote;

  ProfileCubit(this._remote) : super(const ProfileState());

  Future<void> loadProfile() async {
    emit(state.copyWith(status: ProfileStatus.loading));

    try {
      final res = await _remote.getProfile();
      if (res['status'] == true) {
        // The user fields may be nested under `data`/`user`/`user_profile`.
        final raw = res['data'] ?? res['user'] ?? res['user_profile'] ?? res;
        final map = Map<String, dynamic>.from(raw as Map);
        emit(state.copyWith(
          status: ProfileStatus.loaded,
          profile: Profile.fromJson(map),
        ));
        return;
      }
      // status not true → fall through to cache.
      final cached = await _cachedProfile();
      emit(state.copyWith(
        status: cached == null ? ProfileStatus.error : ProfileStatus.loaded,
        profile: cached ?? const Profile(),
        errorMessage: cached == null
            ? (res['message']?.toString() ?? 'Failed to load profile')
            : null,
      ));
    } catch (e) {
      final cached = await _cachedProfile();
      emit(state.copyWith(
        status: cached == null ? ProfileStatus.error : ProfileStatus.loaded,
        profile: cached ?? const Profile(),
        errorMessage: cached == null ? e.toString() : null,
      ));
    }
  }

  Future<Profile?> _cachedProfile() async {
    final cached = await SecureStorage.getUserData();
    if (cached == null || cached.isEmpty) return null;
    try {
      final data = jsonDecode(cached) as Map<String, dynamic>;
      return Profile.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
