import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Read-only field: small grey label above a boxed value, matching the
/// review-step styling used across the app.
class ProfileInfoField extends StatelessWidget {
  final String label;
  final String? value;

  const ProfileInfoField({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final display = (value == null || value!.trim().isEmpty) ? '—' : value!;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.labelSmall),
          SizedBox(height: 6.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              border: Border.all(color: AppColors.grey200),
            ),
            child: Text(
              display,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.black),
            ),
          ),
        ],
      ),
    );
  }
}
