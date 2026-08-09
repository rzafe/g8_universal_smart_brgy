import '../../config/app_config.dart';

class Validators {
  Validators._();

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3) return 'Username must be at least 3 characters';
    return null;
  }

  static String? mpin(String? value) {
    if (value == null || value.isEmpty) return 'PIN is required';
    if (value.length != AppConfig.mpinLength) {
      return 'PIN must be ${AppConfig.mpinLength} digits';
    }
    return null;
  }

  static String? name(String? value, [String fieldName = 'This field']) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$fieldName is required';
    if (v.length < 2) return '$fieldName is too short';
    return null;
  }

  static String? mobile(String? value, [String fieldName = 'Mobile number']) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$fieldName is required';
    // Philippine mobile format: 11 digits beginning with 09.
    if (!RegExp(r'^09\d{9}$').hasMatch(v)) {
      return 'Enter a valid 11-digit $fieldName (09XXXXXXXXX)';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email address is required';
    // Single @, non-empty local part, dotted domain with a 2+ char TLD.
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? required(String? value, [String fieldName = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }
}
