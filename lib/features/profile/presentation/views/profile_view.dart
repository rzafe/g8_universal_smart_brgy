import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../domain/entities/profile.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_info_field.dart';
import '../widgets/profile_section_header.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      endDrawer: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) => AppDrawer(
          userName: state.profile.firstName,
          currentRoute: RoutePaths.profile,
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileHeader(
                    title: 'Profile',
                    onBack: () => context.canPop()
                        ? context.pop()
                        : context.push('/dashboard'),
                    onMenuTap: () => Scaffold.of(context).openEndDrawer(),
                  ),
                  SizedBox(height: 24.h),
                  if (state.status == ProfileStatus.loading ||
                      state.status == ProfileStatus.initial)
                    Padding(
                      padding: EdgeInsets.only(top: 80.h),
                      child: const Center(child: CircularProgressIndicator()),
                    )
                  else if (state.status == ProfileStatus.error)
                    _errorState(context, state.errorMessage)
                  else
                    _content(state.profile),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _content(Profile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(),
        SizedBox(height: 16.h),
        Center(
          child: Text(
            p.displayName.isEmpty ? '—' : p.displayName,
            style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(height: 24.h),
        const ProfileSectionHeader(
          icon: Icons.assignment_ind_outlined,
          title: 'Personal Information',
        ),
        SizedBox(height: 16.h),
        ProfileInfoField(label: 'Name', value: p.fullName),
        ProfileInfoField(label: 'Sex', value: p.sex),
        ProfileInfoField(label: 'Phone Number', value: p.phoneNumber),
        ProfileInfoField(label: 'Email', value: p.email),
        SizedBox(height: 8.h),
        const ProfileSectionHeader(
          icon: Icons.home_outlined,
          title: 'Address',
        ),
        SizedBox(height: 16.h),
        ProfileInfoField(label: 'Province', value: p.province),
        ProfileInfoField(label: 'Municipality', value: p.municipality),
        ProfileInfoField(label: 'Barangay', value: p.barangay),
        ProfileInfoField(label: 'Residence Number', value: p.residenceNumber),
      ],
    ).animate().fadeIn(duration: 350.ms).slideY(
          begin: 0.04,
          end: 0,
          duration: 350.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _errorState(BuildContext context, String? message) {
    return Padding(
      padding: EdgeInsets.only(top: 60.h),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48.w, color: AppColors.grey400),
            SizedBox(height: 12.h),
            Text(
              message ?? 'Could not load your profile.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            SizedBox(height: 16.h),
            TextButton(
              onPressed: () => context.read<ProfileCubit>().loadProfile(),
              child: Text('Retry', style: AppTextStyles.link),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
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
        child: Icon(
          Icons.person,
          size: 52.w,
          color: AppColors.grey400,
        ),
      ),
    );
  }
}
