import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../domain/entities/barangay_id_application.dart';

class BarangayIdSuccessView extends StatelessWidget {
  final BarangayIdResult result;

  const BarangayIdSuccessView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BackButton(color: AppColors.black),
              ),
              SizedBox(height: 20.h),
              _check(),
              SizedBox(height: 24.h),
              _pill('Successful'),
              SizedBox(height: 14.h),
              Text(
                'Request Submitted Successfully',
                textAlign: TextAlign.center,
                style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              _detailsCard(),
              SizedBox(height: 14.h),
              _infoNote(),
              SizedBox(height: 24.h),
              _trackButton(context),
              SizedBox(height: 16.h),
              GestureDetector(
                onTap: () => context.go(RoutePaths.dashboard),
                child: Text(
                  'Back to Home',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _check() {
    return Container(
      width: 150.w,
      height: 150.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.06),
      ),
      child: Container(
        width: 110.w,
        height: 110.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
        child: Container(
          width: 72.w,
          height: 72.w,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: Icon(Icons.check_rounded, color: AppColors.white, size: 40.w),
        ),
      ),
    ).animate().scale(
      duration: 400.ms,
      curve: Curves.easeOutBack,
      begin: const Offset(0.6, 0.6),
      end: const Offset(1, 1),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _detailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(AppConfig.cardBorderRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.badge_outlined, color: AppColors.grey600, size: 34.w),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              children: [
                _detailRow('Application Number', result.applicationNumber),
                SizedBox(height: 8.h),
                _detailRow('Document Type', result.documentType),
                SizedBox(height: 8.h),
                _detailRow(
                  'Submission Date',
                  AppDateField.format(result.submissionDate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoNote() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            color: AppColors.grey600,
            size: 22.w,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Your request has been received and is pending review by the barangay office.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trackButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(
        RoutePaths.comingSoon,
        extra: {'title': 'Track Request'},
      ),
      child: Container(
        width: double.infinity,
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppColors.wizardGradient,
          borderRadius: BorderRadius.circular(28.r),
        ),
        child: Text(
          'Track Request',
          style: AppTextStyles.buttonText.copyWith(letterSpacing: 0.3),
        ),
      ),
    );
  }
}
