import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _userDataKey = 'user_data';
  static const String _rememberedUsernameKey = 'remembered_username';

  static Future<void> saveToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  static Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  static Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }

  static Future<void> saveUserData(String json) async {
    await _storage.write(key: _userDataKey, value: json);
  }

  static Future<String?> getUserData() async {
    return await _storage.read(key: _userDataKey);
  }

  // Remembered username (for the "Remember me" checkbox on login).
  static Future<void> setRememberedUsername(String? username) async {
    if (username == null || username.isEmpty) {
      await _storage.delete(key: _rememberedUsernameKey);
    } else {
      await _storage.write(key: _rememberedUsernameKey, value: username);
    }
  }

  static Future<String?> getRememberedUsername() async {
    return await _storage.read(key: _rememberedUsernameKey);
  }

  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  static Future<bool> isLoggedIn() async {
    final id = await getUserId();
    final data = await getUserData();
    return id != null && id.isNotEmpty && data != null && data.isNotEmpty;
  }
}
