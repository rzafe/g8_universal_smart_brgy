import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../cubit/my_requests_cubit.dart';
import '../cubit/my_requests_state.dart';
import '../widgets/request_list_item.dart';
import '../widgets/status_filter_chips.dart';
import '../widgets/status_summary_grid.dart';

class MyRequestsView extends StatelessWidget {
  const MyRequestsView({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Coming soon')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: BlocBuilder<MyRequestsCubit, MyRequestsState>(
          builder: (context, state) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Icon(Icons.arrow_back_ios_new,
                            size: 20.w, color: AppColors.black),
                      ),
                      SizedBox(width: 8.w),
                      Text('My Requests', style: AppTextStyles.h4),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                if (state.status == MyRequestsStatus.loading ||
                    state.status == MyRequestsStatus.initial)
                  const Expanded(
                      child: Center(child: CircularProgressIndicator()))
                else if (state.status == MyRequestsStatus.error)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "Couldn't load your requests.",
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 16.h),
                            ElevatedButton(
                              onPressed: () => context
                                  .read<MyRequestsCubit>()
                                  .loadRequests(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28.r),
                                ),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 32.w, vertical: 12.h),
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusSummaryGrid(
                            completedCount: state.completedCount,
                            pendingCount: state.pendingCount,
                            scheduledCount: state.scheduledCount,
                            rejectedCount: state.rejectedCount,
                          ),
                          SizedBox(height: 16.h),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  onChanged: (v) => context
                                      .read<MyRequestsCubit>()
                                      .search(v),
                                  decoration: InputDecoration(
                                    hintText: 'Search records...',
                                    prefixIcon: const Icon(Icons.search),
                                    contentPadding: EdgeInsets.symmetric(
                                        vertical: 14.h, horizontal: 17.w),
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(32.r),
                                      borderSide: const BorderSide(
                                          color: AppColors.grey400),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              GestureDetector(
                                onTap: () => _comingSoon(context),
                                child: Container(
                                  width: 41.w,
                                  height: 41.w,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.tune,
                                      color: AppColors.white),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),
                          StatusFilterChips(
                            selected: state.selectedFilter,
                            onSelected: (f) => context
                                .read<MyRequestsCubit>()
                                .selectFilter(f),
                          ),
                          SizedBox(height: 12.h),
                          Text(state.selectedFilter, style: AppTextStyles.h4),
                          SizedBox(height: 9.h),
                          if (state.filteredRequests.isEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 24.h),
                              child: Text('No requests found.',
                                  style: AppTextStyles.bodyMedium),
                            )
                          else
                            ...state.filteredRequests.map(
                              (r) => Padding(
                                padding: EdgeInsets.only(bottom: 9.h),
                                child: RequestListItem(
                                  request: r,
                                  onTap: () => context.push(
                                    RoutePaths.requestDetails,
                                    extra: r,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
