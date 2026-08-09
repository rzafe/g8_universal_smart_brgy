import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../config/app_config.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';

/// Show the "account under review" dialog. Surfaced when a resident whose KYC is
/// still PENDING taps the verification banner — there's nothing to re-submit, so
/// we just reassure them the documents are being reviewed.
Future<void> showAccountPendingDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const AccountPendingDialog(),
  );
}

class AccountPendingDialog extends StatelessWidget {
  const AccountPendingDialog({super.key});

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
                color: AppColors.warning.withValues(alpha: 0.12),
              ),
              child: Icon(Icons.hourglass_top_rounded,
                  color: AppColors.warning, size: 30.w),
            ),
            SizedBox(height: 18.h),
            Text(
              'Account Under Review',
              textAlign: TextAlign.center,
              style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your account is pending verification. Our team is reviewing the '
              'details you submitted — you’ll be notified once it’s approved.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
            ),
            SizedBox(height: 24.h),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                height: 50.h,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  'Got it',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
