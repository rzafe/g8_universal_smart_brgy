import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';

/// Gradient progress bar + "Step x/total" label for the sign-up wizard.
class SignupProgress extends StatelessWidget {
  final int currentStep; // 0-based
  final int totalSteps;

  const SignupProgress({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = (currentStep + 1) / totalSteps;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6.r),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Container(height: 6.h, color: AppColors.grey200),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    height: 6.h,
                    width: constraints.maxWidth * fraction,
                    decoration: const BoxDecoration(
                      gradient: AppColors.wizardGradient,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          'Step ${currentStep + 1}/$totalSteps',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
        ),
      ],
    );
  }
}
