import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Top bar: back button + centered-left title, circular menu button on the right.
class ProfileHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback? onMenuTap;
  final bool showMenu;

  const ProfileHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.onMenuTap,
    this.showMenu = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _circleButton(
          icon: Icons.arrow_back_ios_new,
          color: Colors.transparent,
          iconColor: AppColors.grey800,
          onTap: onBack,
        ),
        SizedBox(width: 4.w),
        Text(
          title,
          style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        if (showMenu && onMenuTap != null)
          _circleButton(
            icon: Icons.menu,
            color: AppColors.grey100,
            iconColor: AppColors.grey800,
            onTap: onMenuTap!,
          ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Icon(icon, size: 20.w, color: iconColor),
        ),
      ),
    );
  }
}
