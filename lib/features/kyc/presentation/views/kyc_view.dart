import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../cubit/kyc_cubit.dart';
import '../cubit/kyc_state.dart';
import '../widgets/kyc_progress.dart';
import '../widgets/kyc_step_header.dart';
import '../widgets/step_kyc_account.dart';
import '../widgets/step_kyc_address.dart';
import '../widgets/step_kyc_personal.dart';

/// Identity verification (KYC) wizard — three steps (Personal Information,
/// Address, Account Information) followed by a "Verification Submitted" success
/// screen. Steps 1 & 2 update the resident's app_users profile; Step 3 is stored
/// in app_kyc for review.
class KycView extends StatefulWidget {
  const KycView({super.key});

  @override
  State<KycView> createState() => _KycViewState();
}

class _KycViewState extends State<KycView> {
  final _stepKeys = List.generate(3, (_) => GlobalKey<FormState>());

  static const _headers = [
    (icon: AppAssets.signupPersonalInfo, title: 'Personal Information'),
    (icon: AppAssets.signupAddress, title: 'Address'),
    (icon: AppAssets.signupAccount, title: 'Account Information'),
  ];

  void _onBack(BuildContext context, int step) {
    if (step > 0) {
      context.read<KycCubit>().prevStep();
    } else {
      context.pop();
    }
  }

  void _onPrimary(BuildContext context, KycState state) {
    final cubit = context.read<KycCubit>();
    final valid = _stepKeys[state.currentStep].currentState?.validate() ?? false;
    if (!valid) return;

    if (state.isLastStep) {
      if (!state.data.documentsComplete) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                  'Please upload your Government ID and Applicant Photo.'),
            ),
          );
        return;
      }
      cubit.submit();
      return;
    }
    cubit.nextStep();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<KycCubit, KycState>(
      listenWhen: (prev, curr) => curr.status == KycStatus.failed,
      listener: (context, state) {
        if (state.status == KycStatus.failed) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage ?? 'Submission failed'),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: switch (state.status) {
              KycStatus.loading =>
                const Center(child: CircularProgressIndicator()),
              KycStatus.submitted => _successScreen(context, state),
              _ => _wizard(context, state),
            },
          ),
        );
      },
    );
  }

  // ─────────────────────────── Wizard ───────────────────────────
  Widget _wizard(BuildContext context, KycState state) {
    final header = _headers[state.currentStep];
    return Column(
      children: [
        _topBar(context, state.currentStep),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
            child: Column(
              children: [
                SizedBox(height: 8.h),
                KycStepHeader(icon: header.icon, title: header.title),
                SizedBox(height: 22.h),
                KycProgress(
                  currentStep: state.currentStep,
                  totalSteps: KycState.totalSteps,
                ),
                SizedBox(height: 24.h),
                _stepBody(state.currentStep),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
          child: _primaryButton(context, state),
        ),
      ],
    );
  }

  Widget _stepBody(int step) {
    switch (step) {
      case 0:
        return StepKycPersonal(formKey: _stepKeys[0]);
      case 1:
        return StepKycAddress(formKey: _stepKeys[1]);
      default:
        return StepKycAccount(formKey: _stepKeys[2]);
    }
  }

  Widget _topBar(BuildContext context, int step) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 24.w, 8.h),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _onBack(context, step),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.black, size: 20),
          ),
          SizedBox(width: 4.w),
          Text(
            'Verification',
            style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(BuildContext context, KycState state) {
    final label = state.isLastStep ? 'Submit' : 'Next';
    final busy = state.status == KycStatus.submitting;
    return GestureDetector(
      onTap: busy ? null : () => _onPrimary(context, state),
      child: Container(
        width: double.infinity,
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(28.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: busy
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation(AppColors.white),
                ),
              )
            : Text(label,
                style: AppTextStyles.buttonText.copyWith(letterSpacing: 0.3)),
      ),
    );
  }

  // ─────────────────────────── Success ───────────────────────────
  Widget _successScreen(BuildContext context, KycState state) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(8.w, 8.h, 24.w, 8.h),
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _goToDashboard(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppColors.black, size: 20),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _successBadge(),
                SizedBox(height: 28.h),
                _pill('Successful'),
                SizedBox(height: 16.h),
                Text(
                  'Verification Submitted',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 24.h),
                _infoNote(),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
          child: _dashboardButton(context),
        ),
      ],
    );
  }

  Widget _successBadge() {
    return Container(
      width: 180.w,
      height: 180.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.06),
      ),
      child: Container(
        width: 132.w,
        height: 132.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
        child: Container(
          width: 88.w,
          height: 88.w,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: Icon(Icons.check_rounded, color: AppColors.white, size: 44.w),
        ),
      ),
    ).animate().scale(
          duration: 400.ms,
          curve: Curves.easeOutBack,
          begin: const Offset(0.6, 0.6),
          end: const Offset(1, 1),
        );
  }

  Widget _pill(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoNote() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.mark_email_read_outlined,
              color: AppColors.grey600, size: 22.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Your verification details have been successfully submitted and '
              'are now being reviewed by our team.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardButton(BuildContext context) {
    return GestureDetector(
      onTap: () => _goToDashboard(context),
      child: Container(
        width: double.infinity,
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(28.r),
        ),
        child: Text('Go to Dashboard',
            style: AppTextStyles.buttonText.copyWith(letterSpacing: 0.3)),
      ),
    );
  }

  /// Return to the dashboard. Popping back to the existing dashboard route lets
  /// it refresh (the dashboard reloads when the KYC push completes); if KYC was
  /// opened without a dashboard underneath, fall back to a direct navigation.
  void _goToDashboard(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.dashboard);
    }
  }
}
