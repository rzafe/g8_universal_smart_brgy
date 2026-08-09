import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../cubit/barangay_id_cubit.dart';

/// Step 5 — read-only review of everything captured in steps 1–4.
class StepIdReview extends StatelessWidget {
  const StepIdReview({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.select((BarangayIdCubit c) => c.state.data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Applicant Information', [
          _row('First Name', d.firstName),
          _row('Middle Name', d.middleName),
          _row('Last Name', d.lastName),
          _row('Sex', d.sex),
          _row('Civil Status', d.civilStatus),
          _row(
            'Date of Birth',
            d.dateOfBirth == null ? null : AppDateField.format(d.dateOfBirth!),
          ),
          _row('Place of Birth', d.placeOfBirth),
          _row('Nationality', d.nationality),
          _row('Email Address', d.email),
          _row('Contact Number', d.contactNumber),
        ]),
        _section('Residential Address', [
          _row('Region', d.region),
          _row('Province', d.province),
          _row('City/Municipality', d.city),
          _row('Barangay', d.barangay),
          _row('Sitio/Purok/Subdivision', d.sitioPurok),
          _row('House No. & Street Address', d.streetAddress),
          _row('Years of Residency', d.yearsOfResidency),
        ]),
        _section('Identification Details', [
          _row('Occupation', d.occupation),
          _row('Blood Type', d.bloodType),
          _row('Emergency Contact Name', d.emergencyContactName),
          _row('Emergency Contact Number', d.emergencyContactNumber),
          _row('Relationship to Emergency Contact', d.emergencyRelationship),
        ]),
        _section('Verification Documents', [
          _row('Applicant Photo', d.applicantPhoto?.name),
          _row('Valid Government ID', d.governmentId?.name),
          _row('Proof of Residency', d.proofOfResidency?.name),
          _row('Birth Certificate', d.birthCertificate?.name),
        ]),
      ],
    );
  }

  Widget _section(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 8.h),
        Text(
          title,
          style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
        ),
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
