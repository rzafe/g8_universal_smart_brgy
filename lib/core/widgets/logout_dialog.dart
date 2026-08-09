import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';
import '../../config/routes/route_paths.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';

/// Show the logout confirmation dialog. On confirm, clears the session via
/// [AuthBloc] (which wipes secure storage) and routes back to Login.
///
/// [context] must be under the app-level [AuthBloc] provider (any in-app screen
/// is). Pass a context that stays mounted while the dialog is open — e.g. don't
/// close the surrounding drawer before calling this.
Future<void> showLogoutDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const LogoutDialog(),
  );
  if (confirmed == true && context.mounted) {
    context.read<AuthBloc>().add(LogoutRequested());
    context.go(RoutePaths.login);
  }
}

/// Logout confirmation dialog. Pops `true` to confirm, `false`/null to cancel.
class LogoutDialog extends StatelessWidget {
  const LogoutDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConfig.cardBorderRadius),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error.withValues(alpha: 0.1),
              ),
              child: Icon(Icons.logout_rounded,
                  color: AppColors.error, size: 30.w),
            ),
            SizedBox(height: 18.h),
            Text(
              'Log Out',
              style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            Text(
              'Are you sure you want to log out of your account?',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: _button(
                    label: 'Cancel',
                    background: AppColors.grey100,
                    foreground: AppColors.grey700,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _button(
                    label: 'Log Out',
                    background: AppColors.error,
                    foreground: AppColors.white,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button({
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodyMedium
              .copyWith(color: foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
