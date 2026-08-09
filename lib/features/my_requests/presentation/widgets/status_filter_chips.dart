import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../cubit/my_requests_state.dart';

class StatusFilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const StatusFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kRequestStatusFilters.map((filter) {
          final isActive = filter == selected;
          return Padding(
            padding: EdgeInsets.only(right: 6.w),
            child: GestureDetector(
              onTap: () => onSelected(filter),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accent : Colors.transparent,
                  border:
                      isActive ? null : Border.all(color: AppColors.grey400),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Text(
                  filter,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isActive ? AppColors.white : AppColors.grey400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
