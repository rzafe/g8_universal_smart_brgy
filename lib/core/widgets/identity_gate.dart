import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';
import '../../config/routes/route_paths.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import 'account_pending_dialog.dart';
import 'face_gate_view.dart';

/// Full identity gate for verified-only actions (requesting documents, applying
/// for a Barangay ID). Returns `true` only when the resident is `VERIFIED` AND
/// passes a live face-match against their KYC photo — so it runs even for
/// already-verified residents, confirming the person holding the phone is the
/// account owner.
///
/// Returns `false` (and shows the appropriate screen) otherwise:
/// - `PENDING`  → "Account Under Review" (KYC submitted, nothing to redo).
/// - `NOT_VERIFIED` / `REJECTED` / unknown → prompt into the KYC flow.
/// - `VERIFIED` but the live selfie doesn't match → blocked at the face gate.
Future<bool> ensureIdentityVerified(BuildContext context, String status) async {
  if (!_isVerified(status)) {
    await _showStatusGate(context, status);
    return false;
  }
  // Verified account → confirm the live person with a face-match check.
  final passed = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const FaceGateView(),
    ),
  );
  return passed == true;
}

bool _isVerified(String status) => status.toUpperCase() == 'VERIFIED';

/// Shows the KYC-status gate for a resident who isn't `VERIFIED` yet.
Future<void> _showStatusGate(BuildContext context, String status) async {
  if (status.toUpperCase() == 'PENDING') {
    await showAccountPendingDialog(context);
    return;
  }
  final goVerify = await showDialog<bool>(
    context: context,
    builder: (_) => const _VerifyRequiredDialog(),
  );
  if (goVerify == true && context.mounted) {
    context.push(RoutePaths.kyc);
  }
}

/// Prompts an unverified resident to complete identity verification before
/// continuing. Pops `true` to start KYC, `false`/null to cancel.
class _VerifyRequiredDialog extends StatelessWidget {
  const _VerifyRequiredDialog();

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
                color: AppColors.accent.withValues(alpha: 0.12),
              ),
              child: Icon(Icons.verified_user_outlined,
                  color: AppColors.accent, size: 30.w),
            ),
            SizedBox(height: 18.h),
            Text(
              'Verify Your Identity',
              textAlign: TextAlign.center,
              style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            Text(
              'Please verify your identity before you can request documents or '
              'apply for a Barangay ID.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: _button(
                    label: 'Not Now',
                    background: AppColors.grey100,
                    foreground: AppColors.grey700,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _button(
                    label: 'Verify Now',
                    background: AppColors.accent,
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
