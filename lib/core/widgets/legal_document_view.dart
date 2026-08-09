import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../../features/profile/presentation/widgets/profile_header.dart';

class LegalSection {
  final String heading;
  final String body;

  const LegalSection({required this.heading, required this.body});
}

class LegalDocumentView extends StatelessWidget {
  final String title;
  final String? effectiveDate;
  final List<LegalSection> sections;

  const LegalDocumentView({
    super.key,
    required this.title,
    this.effectiveDate,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHeader(
                title: title,
                showMenu: false,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.push('/dashboard'),
              ),
              if (effectiveDate != null) ...[
                SizedBox(height: 8.h),
                Text(
                  'Effective Date: $effectiveDate',
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey600),
                ),
              ],
              SizedBox(height: 24.h),
              ...sections.map(_section),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(LegalSection section) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.heading,
            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 8.h),
          Text(
            section.body,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
