import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';

/// "Select OTP Destination" — lets the resident choose where to receive their
/// one-time verification code (SMS or Email).
///
/// UI only: wire [onSms] / [onEmail] to the OTP-send flow when it exists, and
/// [onBack] to override the default pop.
class OtpChannelView extends StatelessWidget {
  final VoidCallback? onBack;
  final VoidCallback? onSms;
  final VoidCallback? onEmail;

  /// Which flow we're in — `'signup'` or `'forgotPin'`. Forwarded down the
  /// shared OTP screens so the final code step knows where to continue.
  final String? flow;

  const OtpChannelView({
    super.key,
    this.onBack,
    this.onSms,
    this.onEmail,
    this.flow,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        variant: BackgroundVariant.topCorner,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Column(
              children: [
                SizedBox(height: 8.h),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left),
                      color: AppColors.primary,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.pop();
                        }
                      },
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                Image.asset(AppAssets.appLogo, width: 90.w),
                SizedBox(height: 200.h),
                Column(
                  children: [
                    Text(
                      'Select OTP Destination',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h2.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Select a preferred channel to receive your '
                      'verification code.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.primary),
                    ),
                    SizedBox(height: 32.h),
                    _channelTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'SMS',
                      // SMS → validate-mobile asks for a mobile number.
                      // An explicit [onSms] callback still overrides.
                      onTap: onSms ??
                          () => context.push(RoutePaths.validateMobile,
                              extra: {'channel': 'sms', 'flow': flow}),
                    ),
                    SizedBox(height: 14.h),
                    _channelTile(
                      icon: Icons.mail_outline_rounded,
                      label: 'Email',
                      badge: true,
                      // Email → validate-mobile asks for an email address.
                      onTap: onEmail ??
                          () => context.push(RoutePaths.validateMobile,
                              extra: {'channel': 'email', 'flow': flow}),
                    ),
                  ],
                ),
                SizedBox(height: 32.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _channelTile({
    required IconData icon,
    required String label,
    bool badge = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: AppColors.grey100,
      borderRadius: BorderRadius.circular(AppConfig.borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 18.h),
          child: Row(
            children: [
              _tileIcon(icon, badge),
              SizedBox(width: 16.w),
              Text(
                label,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tileIcon(IconData icon, bool badge) {
    final base = Icon(icon, color: AppColors.primary, size: 24.w);
    if (!badge) return base;
    // Small accent dot on the Email icon (matches the design).
    return SizedBox(
      width: 26.w,
      height: 24.w,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          base,
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 7.w,
              height: 7.w,
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
