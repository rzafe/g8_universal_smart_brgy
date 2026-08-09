import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../cubit/residency_cubit.dart';
import '../cubit/residency_state.dart';
import '../widgets/residency_progress.dart';
import '../widgets/residency_step_header.dart';
import '../widgets/step_applicant_info.dart';
import '../widgets/step_request_details.dart';
import '../widgets/step_residential_address.dart';
import '../widgets/step_review.dart';

class ResidencyApplicationView extends StatefulWidget {
  const ResidencyApplicationView({super.key});

  @override
  State<ResidencyApplicationView> createState() =>
      _ResidencyApplicationViewState();
}

class _ResidencyApplicationViewState extends State<ResidencyApplicationView> {
  // One form key per editable step (review step has no form).
  final _stepKeys = List.generate(3, (_) => GlobalKey<FormState>());

  static const _headers = [
    (
      icon: AppAssets.sbRequestDetails,
      title: 'Request Details',
      subtitle: 'Provide information about your document request',
    ),
    (
      icon: AppAssets.sbApplicantInfo,
      title: 'Applicant Information',
      subtitle: 'Enter your personal and contact information',
    ),
    (
      icon: AppAssets.sbResidentialAddress,
      title: 'Residential Address',
      subtitle: 'Enter your complete address for residency verification',
    ),
    (
      icon: AppAssets.sbReviewApplication,
      title: 'Review Your Application',
      subtitle: 'Please review the information below before submitting your request',
    ),
  ];

  void _onBack(BuildContext context, int step) {
    if (step > 0) {
      context.read<ResidencyCubit>().prevStep();
    } else {
      context.pop();
    }
  }

  void _onPrimary(BuildContext context, ResidencyState state) {
    final cubit = context.read<ResidencyCubit>();
    if (state.isLastStep) {
      cubit.submit();
      return;
    }
    final key = _stepKeys[state.currentStep];
    if (key.currentState?.validate() ?? false) {
      cubit.nextStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ResidencyCubit, ResidencyState>(
      listenWhen: (prev, curr) =>
          curr.status == ResidencyStatus.submitted ||
          curr.status == ResidencyStatus.failed,
      listener: (context, state) {
        if (state.status == ResidencyStatus.submitted && state.result != null) {
          context.pushReplacement(
            RoutePaths.certificateResidencySuccess,
            extra: state.result,
          );
        } else if (state.status == ResidencyStatus.failed) {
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
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: BlocBuilder<ResidencyCubit, ResidencyState>(
            builder: (context, state) {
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
                          ResidencyStepHeader(
                            icon: header.icon,
                            title: header.title,
                            subtitle: header.subtitle,
                          ),
                          SizedBox(height: 22.h),
                          ResidencyProgress(
                            currentStep: state.currentStep,
                            totalSteps: ResidencyState.totalSteps,
                          ),
                          SizedBox(height: 24.h),
                          // Render only the current step so the layout sizes to
                          // its actual height (IndexedStack would reserve the
                          // tallest step's height, leaving a large blank gap).
                          // Field values persist in the cubit across switches.
                          _stepBody(state.currentStep),
                        ],
                      ),
                    ),
                  ),
                  // Pinned footer — always reachable regardless of form length.
                  Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 12.h),
                    child: _primaryButton(context, state),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _stepBody(int step) {
    switch (step) {
      case 0:
        return StepRequestDetails(formKey: _stepKeys[0]);
      case 1:
        return StepApplicantInfo(formKey: _stepKeys[1]);
      case 2:
        return StepResidentialAddress(formKey: _stepKeys[2]);
      default:
        return const StepReview();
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
          Expanded(
            child: Text(
              'Certificate of Residency Application',
              style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(BuildContext context, ResidencyState state) {
    final label = state.isLastStep ? 'Submit' : 'Continue';
    final busy = state.status == ResidencyStatus.submitting;
    return GestureDetector(
      onTap: busy ? null : () => _onPrimary(context, state),
      child: Container(
        width: double.infinity,
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppColors.wizardGradient,
          borderRadius: BorderRadius.circular(28.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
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
}
