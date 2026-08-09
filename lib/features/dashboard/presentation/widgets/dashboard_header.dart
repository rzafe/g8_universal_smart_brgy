import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Top bar: circular avatar + greeting on the left, circular menu button right.
class DashboardHeader extends StatelessWidget {
  final String userName;
  final VoidCallback onMenuTap;

  const DashboardHeader({
    super.key,
    required this.userName,
    required this.onMenuTap,
  });

  String get _initials {
    final trimmed = userName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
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
        Text.rich(
          TextSpan(
            text: 'Hi, ',
            style: AppTextStyles.h3.copyWith(
              color: AppColors.grey600,
              fontWeight: FontWeight.w500,
            ),
            children: [
              TextSpan(
                text: '$userName!',
                style: AppTextStyles.h3.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Material(
          color: AppColors.grey100,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onMenuTap,
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Icon(Icons.menu, size: 22.w, color: AppColors.grey800),
            ),
          ),
        ),
      ],
    );
  }
}
