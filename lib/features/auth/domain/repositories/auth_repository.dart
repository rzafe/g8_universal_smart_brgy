import '../entities/signup_data.dart';

abstract class AuthRepository {
  Future<Map<String, dynamic>> login({
    required String mobileNumber,
    required String mpin,
  });
  Future<Map<String, dynamic>> register(SignupData data);
  Future<void> logout();
  Future<bool> isLoggedIn();
}
