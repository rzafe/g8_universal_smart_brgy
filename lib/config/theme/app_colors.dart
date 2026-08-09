import 'package:flutter/material.dart';
import '../app_config.dart';

class AppColors {
  AppColors._();

  // Primary palette
  static const Color primary = AppConfig.primaryColor;
  static Color primaryLight = AppConfig.primaryColor.withValues(alpha: 0.1);
  static Color primaryMedium = AppConfig.primaryColor.withValues(alpha: 0.3);

  // Secondary
  static const Color secondary = AppConfig.secondaryColor;
  static const Color accent = AppConfig.accentColor;

  // Orange
  static const Color lightOrange = Color(0xFFFFBC8D);
  static const Color darkOrange = Color(0xFFBD5500);

  // Status
  static const Color error = AppConfig.errorColor;
  static const Color success = AppConfig.successColor;
  static const Color warning = AppConfig.warningColor;

  // Neutral palette
  static const Color white = Colors.white;
  static const Color black = Color(0xFF1A1A2E);
  static const Color grey50 = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey800 = Color(0xFF424242);
  static const Color grey900 = Color(0xFF212121);

  // Request-document card tints (pastel backgrounds + matching label shades)
  static const Color cardPeach = Color(0xFFFDEEE3);
  static const Color cardPeachLabel = Color(0xFFD9742E);
  static const Color cardBlue = Color(0xFFE6EEFB);
  static const Color cardBlueLabel = Color(0xFF2E5AAC);
  static const Color cardPink = Color(0xFFFBE6E8);
  static const Color cardPinkLabel = Color(0xFFC2495A);
  static const Color cardGreen = Color(0xFFE6F4E9);
  static const Color cardGreenLabel = Color(0xFF3C8A56);
  static const Color cardRed = Color(0xFFFFD8D8);
  static const Color cardRedLabel = Color(0xFF866060);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [AppConfig.gradientStart, AppConfig.gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFEE7218), Color(0xFFD55F0C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// CTA button gradient — brand orange.
  static const LinearGradient ctaGradient = accentGradient;

  /// Wizard gradient — horizontal orange → indigo. Used by multi-step form
  /// progress bars and their Continue/Submit buttons.
  static const LinearGradient wizardGradient = LinearGradient(
    colors: [Color(0xFFC5602A), Color(0xFF4B3FCF)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // Shadows
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get mediumShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.15),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];
}
