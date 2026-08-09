import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// CTA banner prompting the user to verify their identity.
///
/// Two states:
/// - [isPending] false → orange "Verify Now" prompt (KYC not started).
/// - [isPending] true  → calmer "Under Review" prompt (KYC submitted, awaiting
///   approval). Tapping it should explain the pending state rather than reopen
///   the KYC flow.
class VerifyIdentityBanner extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isPending;

  const VerifyIdentityBanner({
    super.key,
    this.onTap,
    this.isPending = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16.r);
    final accent = isPending ? AppColors.warning : AppColors.accent;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
          decoration: BoxDecoration(
            gradient: isPending
                ? LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.78)],
                  )
                : AppColors.ctaGradient,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPending
                    ? Icons.hourglass_top_rounded
                    : Icons.warning_amber_rounded,
                color: AppColors.white,
                size: 40.w,
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPending ? 'Verification Under Review' : "You're Almost Ready!",
                      style: AppTextStyles.h4.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      isPending
                          ? 'Your account is pending verification. We’ll notify you once it’s approved.'
                          : 'Verify your identity to unlock all available services and requests.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.lightOrange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isPending ? 'Pending Review' : 'Verify Now',
                        style: AppTextStyles.buttonText.copyWith(
                          fontSize: 13,
                          color: AppColors.darkOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
