// lib/features/about/presentation/views/about_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../profile/presentation/widgets/profile_header.dart';
import '../../../profile/presentation/widgets/profile_section_header.dart';

class AboutView extends StatefulWidget {
  const AboutView({super.key});

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  static const List<String> _features = [
    'Apply for Barangay Clearance',
    'Apply for Certificate of Residency',
    'Apply for Certificate of Indigency',
    'Apply for Barangay Certification',
    'Apply for Barangay ID',
    'Track your requests',
  ];

  String? _versionLine;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _versionLine = 'v${info.version} (${info.buildNumber})';
      });
    } catch (_) {
      // Local device metadata only — omit the version line on failure.
    }
  }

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
                title: 'About',
                showMenu: false,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.push('/dashboard'),
              ),
              SizedBox(height: 24.h),
              _content(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _logo(),
        SizedBox(height: 16.h),
        Center(
          child: Text(
            'Smart Barangay 360',
            style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (_versionLine != null) ...[
          SizedBox(height: 4.h),
          Center(
            child: Text(
              _versionLine!,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey600),
            ),
          ),
        ],
        SizedBox(height: 20.h),
        Text(
          'Smart Barangay 360 brings barangay document requests online — '
          'apply for certificates, clearances, and IDs, and track every '
          'request from your phone.',
          style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
        ),
        SizedBox(height: 24.h),
        const ProfileSectionHeader(
          icon: Icons.checklist_outlined,
          title: 'What you can do',
        ),
        SizedBox(height: 16.h),
        ..._features.map(_featureRow),
        SizedBox(height: 24.h),
        Center(
          child: Text(
            '© 2026 Smart Barangay 360',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey400),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 350.ms).slideY(
          begin: 0.04,
          end: 0,
          duration: 350.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _logo() {
    return Center(
      child: Container(
        width: 96.w,
        height: 96.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.grey100,
          border: Border.all(color: AppColors.grey200, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(AppAssets.appLogo, fit: BoxFit.cover),
      ),
    );
  }

  Widget _featureRow(String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 20.w, color: AppColors.accent),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(label, style: AppTextStyles.bodyMedium),
          ),
        ],
      ),
    );
  }
}
