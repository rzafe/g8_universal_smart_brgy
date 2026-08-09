import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// The 2x2 status-count grid at the top of the My Requests screen. "Pending"
/// takes the Figma design's "Processing" slot — see MyRequestsState docs.
class StatusSummaryGrid extends StatelessWidget {
  final int completedCount;
  final int pendingCount;
  final int scheduledCount;
  final int rejectedCount;

  const StatusSummaryGrid({
    super.key,
    required this.completedCount,
    required this.pendingCount,
    required this.scheduledCount,
    required this.rejectedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _card('Completed', completedCount, AppColors.cardGreen,
                  Icons.check_circle_outline),
            ),
            SizedBox(width: 7.w),
            Expanded(
              child: _card('Pending', pendingCount, AppColors.cardBlue,
                  Icons.hourglass_empty),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            Expanded(
              child: _card('Scheduled', scheduledCount, AppColors.cardPeach,
                  Icons.calendar_today_outlined),
            ),
            SizedBox(width: 7.w),
            Expanded(
              child: _card('Rejected', rejectedCount, AppColors.cardRed,
                  Icons.thumb_down_outlined),
            ),
          ],
        ),
      ],
    );
  }

  Widget _card(String label, int count, Color bg, IconData icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 19.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count',
                    style:
                        AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700)),
                SizedBox(height: 13.h),
                Text(label, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          Icon(icon, size: 28.w, color: AppColors.grey700),
        ],
      ),
    );
  }
}
