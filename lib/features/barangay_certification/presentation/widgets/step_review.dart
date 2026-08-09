import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../cubit/certification_cubit.dart';

/// Step 4 — read-only review of everything captured in steps 1–3.
class StepReview extends StatelessWidget {
  const StepReview({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.select((CertificationCubit c) => c.state.data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Request Details', [
          _row('Are you requesting for others?', d.requesterType),
          _row('What is the purpose of obtaining this certificate?', d.purpose),
          _row('Years of Residency', d.yearsOfResidency),
        ]),
        _section('Applicant Information', [
          _row('Relationship to Applicant', d.relationship),
          _row('First Name', d.firstName),
          _row('Middle Name', d.middleName),
          _row('Last Name', d.lastName),
          _row('Sex', d.sex),
          _row('Civil Status', d.civilStatus),
          _row('Date of Birth',
              d.dateOfBirth == null ? null : AppDateField.format(d.dateOfBirth!)),
          _row('Place of Birth', d.placeOfBirth),
          _row('Email Address', d.email),
          _row('Contact Number', d.contactNumber),
        ]),
        _section('Residential Address', [
          _row('Region', d.region),
          _row('Province', d.province),
          _row('City/Municipality', d.city),
          _row('Barangay', d.barangay),
          _row('House No. & Street Address', d.streetAddress),
        ]),
      ],
    );
  }

  Widget _section(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 8.h),
        Text(title, style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700)),
        SizedBox(height: 12.h),
        ...rows,
        SizedBox(height: 12.h),
        Divider(color: AppColors.grey200, height: 1),
      ],
    );
  }

  Widget _row(String label, String? value) {
    final display = (value == null || value.trim().isEmpty) ? '—' : value;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.labelSmall),
          SizedBox(height: 6.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              border: Border.all(color: AppColors.grey200),
            ),
            child: Text(
              display,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.black),
            ),
          ),
        ],
      ),
    );
  }
}
