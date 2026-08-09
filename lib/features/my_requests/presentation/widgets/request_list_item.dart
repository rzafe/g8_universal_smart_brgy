import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/request_summary.dart';

class RequestListItem extends StatelessWidget {
  final RequestSummary request;
  final VoidCallback onTap;

  const RequestListItem({
    super.key,
    required this.request,
    required this.onTap,
  });

  ({Color bg, Color label, IconData icon}) get _typeStyle =>
      switch (request.documentType.toUpperCase()) {
        'CLEARANCE' => (
            bg: AppColors.cardPeach,
            label: AppColors.cardPeachLabel,
            icon: Icons.badge_outlined,
          ),
        'RESIDENCY' => (
            bg: AppColors.cardBlue,
            label: AppColors.cardBlueLabel,
            icon: Icons.home_outlined,
          ),
        'INDIGENCY' => (
            bg: AppColors.cardPink,
            label: AppColors.cardPinkLabel,
            icon: Icons.volunteer_activism_outlined,
          ),
        'BARANGAY_CERT' => (
            bg: AppColors.cardGreen,
            label: AppColors.cardGreenLabel,
            icon: Icons.description_outlined,
          ),
        _ => (
            bg: AppColors.grey200,
            label: AppColors.grey600,
            icon: Icons.description_outlined,
          ),
      };

  ({Color bg, Color border, Color label}) get _statusStyle =>
      switch (request.status.toUpperCase()) {
        'COMPLETED' => (
            bg: AppColors.cardGreen,
            border: AppColors.cardGreenLabel,
            label: AppColors.cardGreenLabel,
          ),
        'SCHEDULED' => (
            bg: AppColors.cardPeach,
            border: AppColors.cardPeachLabel,
            label: AppColors.cardPeachLabel,
          ),
        'REJECTED' => (
            bg: AppColors.cardRed,
            border: AppColors.cardRedLabel,
            label: AppColors.cardRedLabel,
          ),
        _ => (
            bg: AppColors.cardBlue,
            border: AppColors.cardBlueLabel,
            label: AppColors.cardBlueLabel,
          ),
      };

  String get _statusLabel {
    switch (request.status.toUpperCase()) {
      case 'COMPLETED':
        return 'Completed';
      case 'SCHEDULED':
        return 'Scheduled';
      case 'REJECTED':
        return 'Rejected';
      case 'PENDING':
        return 'Pending';
      default:
        return request.status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = _typeStyle;
    final statusStyle = _statusStyle;
    final radius = BorderRadius.circular(12.r);
    return Material(
      color: AppColors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 10.h),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppColors.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 31.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: type.bg,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                alignment: Alignment.center,
                child: Icon(type.icon, size: 18.w, color: type.label),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.documentTypeLabel,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.black, fontSize: 12),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      request.applicationNumber,
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.grey600, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: statusStyle.bg,
                      border: Border.all(color: statusStyle.border),
                      borderRadius: BorderRadius.circular(15.r),
                    ),
                    child: Text(
                      _statusLabel,
                      style: AppTextStyles.caption
                          .copyWith(color: statusStyle.label, fontSize: 7.sp),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    request.displayDate,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.grey600, fontSize: 7.sp),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
