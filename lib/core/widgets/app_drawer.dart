import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/routes/route_paths.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../network/api_client.dart';
import 'logout_dialog.dart';

/// Shared end-drawer used by dashboard, profile, and other authenticated
/// screens. Mirrors the Figma "Frame 1177" menu design: avatar + greeting,
/// a "Menu" section, and a "Settings" section.
class AppDrawer extends StatelessWidget {
  final String userName;
  final String currentRoute;

  const AppDrawer({
    super.key,
    required this.userName,
    required this.currentRoute,
  });

  String get _initials {
    final trimmed = userName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  void _openComingSoon(BuildContext context, String title) {
    Navigator.of(context).pop();
    context.push(RoutePaths.comingSoon, extra: {'title': title});
  }

  /// Sends a change-PIN OTP to the resident's own mobile number (the backend
  /// resolves the recipient from the JWT — no identifier is sent), then opens
  /// the shared OTP-entry screen. Errors surface as a SnackBar and keep the
  /// resident on the current screen.
  ///
  /// The messenger and router are captured *before* popping the drawer: by
  /// the time the OTP request round-trips, the drawer's close animation has
  /// finished and its own [context] is unmounted, so re-deriving either from
  /// [context] afterward would silently no-op instead of navigating.
  Future<void> _startChangePin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    final ds = AuthRemoteDataSource(ApiClient());
    try {
      final resp = await ds.sendChangePinOtp();
      if (resp['status'] != true) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(
                (resp['message'] as String?) ?? 'Failed to send OTP'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ));
        return;
      }
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Failed to send OTP. Please try again.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      return;
    }
    router.push(RoutePaths.otpCode, extra: {'flow': 'changePin'});
  }

  void _goToDashboard(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.dashboard) {
      context.go(RoutePaths.dashboard);
    }
  }

  void _goToProfile(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.profile) {
      context.push(RoutePaths.profile);
    }
  }

  void _goToMyRequests(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.myRequests) {
      context.push(RoutePaths.myRequests);
    }
  }

  void _goToEditProfile(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.profileUpdate) {
      context.push(RoutePaths.profileUpdate);
    }
  }

  void _goToDeleteAccount(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.deleteAccount) {
      context.push(RoutePaths.deleteAccount);
    }
  }

  void _goToAbout(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.about) {
      context.push(RoutePaths.about);
    }
  }

  void _goToPrivacyPolicy(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.privacyPolicy) {
      context.push(RoutePaths.privacyPolicy);
    }
  }

  void _goToTerms(BuildContext context) {
    Navigator.of(context).pop();
    if (currentRoute != RoutePaths.termsConditions) {
      context.push(RoutePaths.termsConditions);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.white,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 12.h),
          children: [
            _header(),
            SizedBox(height: 24.h),
            _sectionLabel('Menu'),
            SizedBox(height: 8.h),
            _tile(
              context,
              icon: Icons.home_outlined,
              label: 'Home',
              active: currentRoute == RoutePaths.dashboard,
              onTap: () => _goToDashboard(context),
            ),
            _tile(
              context,
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              onTap: () => _openComingSoon(context, 'Notifications'),
            ),
            _tile(
              context,
              icon: Icons.description_outlined,
              label: 'My Requests',
              active: currentRoute == RoutePaths.myRequests,
              onTap: () => _goToMyRequests(context),
            ),
            _tile(
              context,
              icon: Icons.person_outline,
              label: 'Profile',
              active: currentRoute == RoutePaths.profile,
              onTap: () => _goToProfile(context),
            ),
            _tile(
              context,
              icon: Icons.info_outline,
              label: 'About',
              active: currentRoute == RoutePaths.about,
              onTap: () => _goToAbout(context),
            ),
            SizedBox(height: 16.h),
            _sectionLabel('Settings'),
            SizedBox(height: 8.h),
            _tile(
              context,
              icon: Icons.manage_accounts_outlined,
              label: 'Change Account Information',
              active: currentRoute == RoutePaths.profileUpdate,
              onTap: () => _goToEditProfile(context),
            ),
            _tile(
              context,
              icon: Icons.lock_outline,
              label: 'Change Password',
              onTap: () => _startChangePin(context),
            ),
            _tile(
              context,
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy Policy',
              active: currentRoute == RoutePaths.privacyPolicy,
              onTap: () => _goToPrivacyPolicy(context),
            ),
            _tile(
              context,
              icon: Icons.gavel_outlined,
              label: 'Terms and Conditions',
              active: currentRoute == RoutePaths.termsConditions,
              onTap: () => _goToTerms(context),
            ),
            // _tile(
            //   context,
            //   icon: Icons.report_problem_outlined,
            //   label: 'Report Issue',
            //   onTap: () => _openComingSoon(context, 'Report Issue'),
            // ),
            _tile(
              context,
              icon: Icons.logout,
              label: 'Log Out',
              onTap: () => showLogoutDialog(context),
              color: AppColors.error,
            ),
            _tile(
              context,
              icon: Icons.delete_outline,
              label: 'Delete Account',
              onTap: () => _goToDeleteAccount(context),
              color: AppColors.error,
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 48.w,
          height: 48.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
          ),
          alignment: Alignment.center,
          child: Text(
            _initials,
            style: AppTextStyles.h4.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Hi, ',
              style: AppTextStyles.h4.copyWith(
                color: AppColors.grey600,
                fontWeight: FontWeight.w500,
              ),
              children: [
                TextSpan(
                  text: '$userName!',
                  style: AppTextStyles.h4.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
    Color? color,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Material(
        color: active ? AppColors.grey100 : Colors.transparent,
        borderRadius: BorderRadius.circular(51),
        child: InkWell(
          borderRadius: BorderRadius.circular(51),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 10.h),
            child: Row(
              children: [
                Icon(icon, size: 22.w, color: color ?? AppColors.accent),
                SizedBox(width: 16.w),
                Expanded(
                  child: Text(
                    label,
                    style: color != null
                        ? AppTextStyles.bodyMedium.copyWith(color: color)
                        : AppTextStyles.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
