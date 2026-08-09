import 'dart:convert';

import '../../domain/entities/signup_data.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../../../../core/utils/secure_storage.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> login({
    required String mobileNumber,
    required String mpin,
  }) async {
    final response =
        await _remoteDataSource.login(mobileNumber: mobileNumber, mpin: mpin);
    if (response['status'] == true) {
      await SecureStorage.saveToken(response['jwt'] ?? '');
      await SecureStorage.saveUserId(response['user_profile_id'] ?? '');
      final userData = response['data'];
      if (userData != null) {
        await SecureStorage.saveUserData(jsonEncode(userData));
      }
    }
    return response;
  }

  @override
  Future<Map<String, dynamic>> register(SignupData data) async {
    // Create the account only. The session is NOT persisted: the wizard shows a
    // success screen and the resident logs in afterwards (see AuthRegistered).
    return _remoteDataSource.register(data);
  }

  @override
  Future<void> logout() async {
    await SecureStorage.clearAll();
  }

  @override
  Future<bool> isLoggedIn() async {
    return await SecureStorage.isLoggedIn();
  }
}
