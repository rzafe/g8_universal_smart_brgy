import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../cubit/profile_update_cubit.dart';
import '../cubit/profile_update_state.dart';

/// Lists the resident's own profile-update requests with their review status.
/// Ported from cebu_lgu's ProfileUpdateRequestsListView, restyled to Smart
/// Barangay's design system.
class ProfileUpdateRequestsListView extends StatelessWidget {
  const ProfileUpdateRequestsListView({super.key});

  static Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return AppColors.success;
      case 'REJECTED':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  static IconData _statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return Icons.check_circle_outline;
      case 'REJECTED':
        return Icons.cancel_outlined;
      default:
        return Icons.schedule;
    }
  }

  static String _formatFieldName(String name) => name
      .split('_')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go(RoutePaths.profile),
                    child: Icon(Icons.arrow_back_ios_new,
                        size: 20.w, color: AppColors.black),
                  ),
                  SizedBox(width: 8.w),
                  Text('Update Requests', style: AppTextStyles.h4),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: BlocBuilder<ProfileUpdateCubit, ProfileUpdateState>(
                builder: (context, state) {
                  if (state.status == ProfileUpdateStatus.loadingRequests ||
                      state.status == ProfileUpdateStatus.initial) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == ProfileUpdateStatus.error) {
                    return _errorState(context, state.errorMessage);
                  }
                  final requests = state.requests;
                  if (requests.isEmpty) {
                    return _emptyState();
                  }
                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                    itemCount: requests.length,
                    itemBuilder: (context, index) =>
                        _requestCard(requests[index], index),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> req, int index) {
    final status = (req['status'] ?? 'PENDING').toString();
    final color = _statusColor(status);
    final requestedAt = (req['requested_at'] ?? '').toString();
    final date = requestedAt.length >= 10 ? requestedAt.substring(0, 10) : '';
    final remarks = (req['admin_remarks'] ?? '').toString();

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.grey200),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_statusIcon(status), color: color, size: 20.w),
              SizedBox(width: 8.w),
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: AppTextStyles.bodySmall
                      .copyWith(color: color, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              if (date.isNotEmpty)
                Text(date, style: AppTextStyles.caption),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            _formatFieldName((req['field_name'] ?? '').toString()),
            style:
                AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 4.h),
          _valueRow('Current', (req['current_value'] ?? '—').toString(),
              AppColors.grey600),
          _valueRow('Requested', (req['requested_value'] ?? '').toString(),
              AppColors.primary),
          if (remarks.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                'Admin: $remarks',
                style: AppTextStyles.bodySmall.copyWith(
                    fontStyle: FontStyle.italic, color: AppColors.grey600),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(
        delay: Duration(milliseconds: 60 * index), duration: 350.ms);
  }

  Widget _valueRow(String label, String value, Color valueColor) {
    return Padding(
      padding: EdgeInsets.only(top: 2.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78.w,
            child: Text('$label:', style: AppTextStyles.bodySmall),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: AppTextStyles.bodySmall.copyWith(
                  color: valueColor, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.description_outlined,
              size: 48.w, color: AppColors.grey400),
          SizedBox(height: 12.h),
          Text('No update requests yet.',
              style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  Widget _errorState(BuildContext context, String? message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48.w, color: AppColors.grey400),
            SizedBox(height: 12.h),
            Text(
              message ?? 'Could not load your requests.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            SizedBox(height: 16.h),
            TextButton(
              onPressed: () =>
                  context.read<ProfileUpdateCubit>().loadRequests(),
              child: Text('Retry', style: AppTextStyles.link),
            ),
          ],
        ),
      ),
    );
  }
}
