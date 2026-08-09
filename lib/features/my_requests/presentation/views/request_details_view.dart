import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/request_summary.dart';

/// Read-only "Status" detail screen for a single request. Receives an
/// already-loaded [RequestSummary] (via GoRouter's `extra`) — no network
/// call, no cubit. See docs/superpowers/specs/2026-07-03-request-details-view-design.md
/// for why the timeline is 2 steps (not Figma's 5 fabricated stages) and why
/// Appointment Details/Requirements/Notes are hardcoded or blank.
class RequestDetailsView extends StatelessWidget {
  final RequestSummary request;

  const RequestDetailsView({super.key, required this.request});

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

  ({Color color, String label, String description}) get _currentStatus =>
      switch (request.status.toUpperCase()) {
        'COMPLETED' => (
            color: AppColors.cardGreenLabel,
            label: 'Completed',
            description: 'Your request has been successfully completed.',
          ),
        'SCHEDULED' => (
            color: AppColors.cardPeachLabel,
            label: 'Scheduled',
            description: 'Your appointment has been confirmed.',
          ),
        'REJECTED' => (
            color: AppColors.cardRedLabel,
            label: 'Rejected',
            description:
                'Your request could not be approved. Please review the requirements and resubmit if needed.',
          ),
        _ => (
            color: AppColors.cardBlueLabel,
            label: 'Pending',
            description:
                'Your request has been received and is awaiting review.',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final type = _typeStyle;
    final currentStatus = _currentStatus;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Icon(Icons.arrow_back_ios_new,
                        size: 20.w, color: AppColors.black),
                  ),
                  SizedBox(width: 8.w),
                  Text('Status', style: AppTextStyles.h4),
                ],
              ),
              SizedBox(height: 24.h),
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 78.w,
                      height: 78.w,
                      decoration: BoxDecoration(
                          color: type.bg, shape: BoxShape.circle),
                      child: Icon(type.icon, size: 36.w, color: type.label),
                    ),
                    SizedBox(height: 13.h),
                    Text(request.documentTypeLabel, style: AppTextStyles.h4),
                    SizedBox(height: 4.h),
                    Text(request.applicationNumber,
                        style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              Text(
                'Status Timeline',
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.black, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 13.h),
              _timelineRow(
                color: AppColors.cardBlueLabel,
                label: 'Submitted',
                description:
                    'Your request has been received and is awaiting review.',
                date: request.displayDate,
                isLast: false,
              ),
              _timelineRow(
                color: currentStatus.color,
                label: currentStatus.label,
                description: currentStatus.description,
                date: null,
                isLast: true,
              ),
              SizedBox(height: 24.h),
              _sectionLabel('Appointment Details'),
              SizedBox(height: 10.h),
              _detailsCard([
                _detailRow('Date', '—'),
                _detailRow('Time', '—'),
                _detailRow('Venue/Location', '—'),
              ]),
              SizedBox(height: 24.h),
              _sectionLabel('Requirements'),
              SizedBox(height: 10.h),
              _bulletCard(const [
                'Valid Government ID',
                'Proof of Residency',
                'Supporting Documents',
                'Photocopies (if required)',
              ]),
              SizedBox(height: 24.h),
              _sectionLabel('Notes & Instructions'),
              SizedBox(height: 10.h),
              _bulletCard(const [
                'Arrive 15 minutes early.',
                'Bring original copies of all documents.',
                'Late arrivals may need to be rescheduled.',
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: AppTextStyles.labelMedium
            .copyWith(color: AppColors.black, fontWeight: FontWeight.w600),
      );

  Widget _timelineRow({
    required Color color,
    required String label,
    required String description,
    required String? date,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 18.w,
                height: 18.w,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(Icons.check, size: 12.w, color: AppColors.white),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 1, color: AppColors.grey300),
                ),
            ],
          ),
          SizedBox(width: 18.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16.h),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: color, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8.h),
                    Text(description,
                        style:
                            AppTextStyles.bodySmall.copyWith(color: AppColors.black)),
                    if (date != null) ...[
                      SizedBox(height: 8.h),
                      Text(date, style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(List<Widget> rows) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(children: rows),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 11.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600)),
          Text(value,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.black, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _bulletCard(List<String> items) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (item) => Padding(
                padding: EdgeInsets.only(bottom: 5.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.grey600)),
                    Expanded(
                      child: Text(item,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.grey600)),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
