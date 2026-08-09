import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../domain/entities/delete_account_options.dart';
import '../cubit/delete_account_cubit.dart';
import '../cubit/delete_account_state.dart';

/// Settings > Delete Account — the resident picks a reason (or "Others" with
/// a free-text field) and confirms; deletion is immediate, with no admin
/// approval step, so this screen also owns the confirmation dialog.
class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({super.key});

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  String? _selectedReason;
  final _otherController = TextEditingController();

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _confirmAndSubmit() async {
    if (_selectedReason == null) {
      _snack('Please choose a reason.');
      return;
    }
    final isOthers = _selectedReason == DeleteAccountOptions.others;
    final otherReason = _otherController.text.trim();
    if (isOthers && otherReason.isEmpty) {
      _snack('Please specify your reason.');
      return;
    }

    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ConfirmDeleteDialog(),
    );
    if (confirmed != true || !mounted) return;

    context.read<DeleteAccountCubit>().submit(
          reason: _selectedReason!,
          otherReason: isOthers ? otherReason : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: BlocConsumer<DeleteAccountCubit, DeleteAccountState>(
          listener: (context, state) {
            if (state.status == DeleteAccountStatus.submitted) {
              context.read<AuthBloc>().add(LogoutRequested());
              context.go(RoutePaths.login);
            } else if (state.status == DeleteAccountStatus.error) {
              _snack(state.errorMessage ?? 'Something went wrong.');
            }
          },
          builder: (context, state) {
            final submitting = state.status == DeleteAccountStatus.submitting;
            return Column(
              children: [
                _topBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _warningBanner(),
                        SizedBox(height: 20.h),
                        _reasonCard(),
                        SizedBox(height: 20.h),
                        AppButton(
                          text: 'Delete Account',
                          icon: Icons.delete_outline,
                          isLoading: submitting,
                          backgroundColor: AppColors.error,
                          onPressed: submitting ? null : _confirmAndSubmit,
                        ),
                      ],
                    ).animate().fadeIn(duration: 350.ms).slideY(
                          begin: 0.04,
                          end: 0,
                          duration: 350.ms,
                          curve: Curves.easeOut,
                        ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () =>
                context.canPop() ? context.pop() : context.go(RoutePaths.profile),
            child: Icon(Icons.arrow_back_ios_new,
                size: 20.w, color: AppColors.black),
          ),
          SizedBox(width: 8.w),
          Text('Delete Account', style: AppTextStyles.h4),
        ],
      ),
    );
  }

  Widget _warningBanner() {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'This will permanently deactivate your account. You will be '
              'logged out immediately and won\'t be able to sign back in.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reasonCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.grey200),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Why are you deleting your account?',
            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8.h),
          RadioGroup<String>(
            groupValue: _selectedReason,
            onChanged: (v) => setState(() => _selectedReason = v),
            child: Column(
              children: DeleteAccountOptions.reasons.map(_reasonTile).toList(),
            ),
          ),
          if (_selectedReason == DeleteAccountOptions.others) ...[
            SizedBox(height: 8.h),
            AppTextField(
              label: 'Please specify',
              hint: 'Tell us why',
              controller: _otherController,
              maxLines: 3,
            ),
          ],
        ],
      ),
    );
  }

  Widget _reasonTile(String reason) {
    final label = reason == DeleteAccountOptions.others ? 'Others' : reason;
    return RadioListTile<String>(
      value: reason,
      activeColor: AppColors.primary,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: AppTextStyles.bodyMedium),
    );
  }
}

class _ConfirmDeleteDialog extends StatelessWidget {
  const _ConfirmDeleteDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConfig.cardBorderRadius),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error.withValues(alpha: 0.1),
              ),
              child: Icon(Icons.delete_forever_rounded,
                  color: AppColors.error, size: 30.w),
            ),
            SizedBox(height: 18.h),
            Text(
              'Delete Account',
              style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            Text(
              'This action cannot be undone. Are you sure you want to '
              'permanently delete your account?',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: _button(
                    label: 'Cancel',
                    background: AppColors.grey100,
                    foreground: AppColors.grey700,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _button(
                    label: 'Delete',
                    background: AppColors.error,
                    foreground: AppColors.white,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button({
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodyMedium
              .copyWith(color: foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
