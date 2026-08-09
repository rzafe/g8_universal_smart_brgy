import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../cubit/barangay_id_cubit.dart';
import '../cubit/barangay_id_state.dart';
import '../widgets/id_progress.dart';
import '../widgets/id_step_header.dart';
import '../widgets/step_applicant_info.dart';
import '../widgets/step_identification_details.dart';
import '../widgets/step_id_review.dart';
import '../widgets/step_residential_address.dart';
import '../widgets/step_verification_documents.dart';

class BarangayIdApplicationView extends StatefulWidget {
  const BarangayIdApplicationView({super.key});

  @override
  State<BarangayIdApplicationView> createState() =>
      _BarangayIdApplicationViewState();
}

class _BarangayIdApplicationViewState extends State<BarangayIdApplicationView> {
  // Form keys for the three text-input steps (0,1,2). The verification step (3)
  // validates picked documents; the review step (4) has no form.
  final _stepKeys = List.generate(3, (_) => GlobalKey<FormState>());

  static const _headers = [
    (
      icon: AppAssets.sbApplicantInfo,
      title: 'Applicant Information',
      subtitle: 'Provide your personal information for identification purposes',
    ),
    (
      icon: AppAssets.sbResidentialAddress,
      title: 'Residential Address',
      subtitle: 'Provide your current address within the barangay',
    ),
    (
      icon: AppAssets.sbIdDetails,
      title: 'Identification Details',
      subtitle: 'Provide information needed for your Barangay ID',
    ),
    (
      icon: AppAssets.sbVerifyDocument,
      title: 'Verification Documents',
      subtitle:
          'Upload the required documents to verify your identity and process your Barangay ID application',
    ),
    (
      icon: AppAssets.sbReviewApplication,
      title: 'Review Your Application',
      subtitle:
          'Please review the information below before submitting your request',
    ),
  ];

  void _onBack(BuildContext context, int step) {
    if (step > 0) {
      context.read<BarangayIdCubit>().prevStep();
    } else {
      context.pop();
    }
  }

  void _onPrimary(BuildContext context, BarangayIdState state) {
    final cubit = context.read<BarangayIdCubit>();
    if (state.isLastStep) {
      cubit.submit();
      return;
    }
    // Verification step — gate on required documents.
    if (state.currentStep == 3) {
      if (state.data.requiredDocsComplete) {
        cubit.nextStep();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please upload your Applicant Photo and Valid Government ID.',
            ),
          ),
        );
      }
      return;
    }
    // Text-input steps — validate the active form.
    final key = _stepKeys[state.currentStep];
    if (key.currentState?.validate() ?? false) {
      cubit.nextStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BarangayIdCubit, BarangayIdState>(
      listenWhen: (prev, curr) =>
          curr.status == BarangayIdStatus.submitted ||
          curr.status == BarangayIdStatus.failed,
      listener: (context, state) {
        if (state.status == BarangayIdStatus.submitted &&
            state.result != null) {
          context.pushReplacement(
            RoutePaths.barangayIdSuccess,
            extra: state.result,
          );
        } else if (state.status == BarangayIdStatus.failed) {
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
          child: BlocBuilder<BarangayIdCubit, BarangayIdState>(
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
                          IdStepHeader(
                            icon: header.icon,
                            title: header.title,
                            subtitle: header.subtitle,
                          ),
                          SizedBox(height: 22.h),
                          IdProgress(
                            currentStep: state.currentStep,
                            totalSteps: BarangayIdState.totalSteps,
                          ),
                          SizedBox(height: 24.h),
                          // Render only the current step so the layout sizes to
                          // its actual height. Field values persist in the cubit.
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
        return StepApplicantInfo(formKey: _stepKeys[0]);
      case 1:
        return StepResidentialAddress(formKey: _stepKeys[1]);
      case 2:
        return StepIdentificationDetails(formKey: _stepKeys[2]);
      case 3:
        return const StepVerificationDocuments();
      default:
        return const StepIdReview();
    }
  }

  Widget _topBar(BuildContext context, int step) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 24.w, 8.h),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _onBack(context, step),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.black,
              size: 20,
            ),
          ),
          Expanded(
            child: Text(
              'Barangay ID Application',
              style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(BuildContext context, BarangayIdState state) {
    final label = state.isLastStep ? 'Submit' : 'Continue';
    final busy = state.status == BarangayIdStatus.submitting;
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
            : Text(
                label,
                style: AppTextStyles.buttonText.copyWith(letterSpacing: 0.3),
              ),
      ),
    );
  }
}
