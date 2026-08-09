import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Section label with a leading brand-orange icon, e.g. "Personal Information".
class ProfileSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const ProfileSectionHeader({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22.w, color: AppColors.accent),
        SizedBox(width: 10.w),
        Text(
          title,
          style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
