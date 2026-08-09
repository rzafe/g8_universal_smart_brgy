import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';

/// Wide navy CTA card for applying for a Barangay ID.
class ApplyIdCard extends StatelessWidget {
  final VoidCallback onTap;

  const ApplyIdCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18.r);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22.h),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: radius,
            boxShadow: AppColors.mediumShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(AppAssets.applyBarangayId, width: 35.w),
                  Spacer(),
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_outward,
                      size: 18.w,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10,),
              Text(
                'Apply for Barangay ID',
                style: AppTextStyles.h4.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
