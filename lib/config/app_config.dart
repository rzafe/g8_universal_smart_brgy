import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Central configuration for the STRAT360 Smart Barangay app.
/// Change these values to rebrand.
class AppConfig {
  AppConfig._();

  // ─── App Identity ──────────────────────────────────────────────
  static const String appName = 'Smart Barangay';

  /// App version, sourced from the native build at runtime via
  /// [loadPackageInfo]. Empty until loaded (e.g. very early startup or tests).
  static String appVersion = '';

  /// Loads [appVersion] from the platform package metadata (pubspec version).
  /// Call once during app startup, before the UI reads [appVersion].
  static Future<void> loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) appVersion = info.version;
    } catch (_) {
      // Keep the fallback above (empty → the UI simply hides the version).
    }
  }

  // ─── Colors (STRAT360 brand: navy + orange) ────────────────────
  static const Color primaryColor = Color(0xFF1F3C88); // Navy blue
  static const Color secondaryColor = Color(0xFF16306B); // Deeper navy
  static const Color accentColor = Color(0xFFEE7218); // Brand orange
  static const Color errorColor = Color(0xFFE53935);
  static const Color successColor = Color(0xFF43A047);
  static const Color warningColor = Color(0xFFFFA726);

  static const Color gradientStart = Color(0xFF1F3C88);
  static const Color gradientEnd = Color(0xFF16306B);

  // Backgrounds
  static const Color scaffoldLight = Colors.white;
  static const Color scaffoldDark = Color(0xFF121212);
  static const Color cardLight = Colors.white;
  static const Color cardDark = Color(0xFF1E1E1E);

  // ─── Feature Toggles ──────────────────────────────────────────
  static const bool enableDarkMode = false;

  // ─── API Configuration ────────────────────────────────────────
  // Smart Barangay backend (see backend/). For local dev with
  // `sam local start-api`, use http://10.0.2.2:3000 on Android emulator.
  static const String apiBaseUrl = 'https://sr3bz2gbf3.execute-api.ap-southeast-1.amazonaws.com/Prod';
  static const String loginPath = '/';
  static const String postPath = '/';
  static const String dbName = 'smart_barangay_360_db';

  // ─── UI Constants ─────────────────────────────────────────────
  static const double borderRadius = 16.0;
  static const double cardBorderRadius = 20.0;
  static const double buttonHeight = 56.0;
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration splashDuration = Duration(milliseconds: 2500);

  // ─── Auth contract ────────────────────────────────────────────
  static const int mpinLength = 4;

  /// Display/sender name attached to OTP messages (SMS & email); sent to the
  /// backend as `sender_name` and used as the Synermaxx SMS originator (sender
  /// ID). NOTE: this mask must be REGISTERED/APPROVED with Synermaxx to actually
  /// deliver — an unapproved mask still gets an ACK but never reaches the phone.
  static const String smsSenderName = 'G8 Research';
}
