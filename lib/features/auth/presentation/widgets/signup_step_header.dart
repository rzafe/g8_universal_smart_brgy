import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Centered sign-up step header: navy circle icon, title, and subtitle.
///
/// Mirrors the visual language of the app's document wizards (Clearance /
/// Barangay ID) while staying local to the auth feature.
class SignupStepHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const SignupStepHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72.w,
          height: 72.w,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.white, size: 32.w),
        ),
        SizedBox(height: 16.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ],
    );
  }
}
