import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/profile_update_cubit.dart';
import '../cubit/profile_update_state.dart';

/// Edit Profile — residents queue changes to their own account fields and
/// submit them for barangay-admin review. Ported from cebu_lgu's
/// ProfileUpdateRequestView, restyled to Smart Barangay's design system and
/// remapped to its app_users columns.
class ProfileUpdateRequestView extends StatefulWidget {
  const ProfileUpdateRequestView({super.key});

  @override
  State<ProfileUpdateRequestView> createState() =>
      _ProfileUpdateRequestViewState();
}

class _ProfileUpdateRequestViewState extends State<ProfileUpdateRequestView> {
  // Resident-editable app_users columns → human labels. Keys must match the
  // backend ALLOWED_FIELDS list in endpoints/profile.py.
  static const Map<String, String> _editableFields = {
    'first_name': 'First Name',
    'middle_name': 'Middle Name',
    'last_name': 'Last Name',
    'suffix_name': 'Suffix',
    'sex': 'Sex',
    'civil_status': 'Civil Status',
    'date_of_birth': 'Date of Birth',
    'email': 'Email',
    'contact_number': 'Phone Number',
    'province': 'Province',
    'municipality': 'Municipality',
    'barangay': 'Barangay',
    'street_address': 'Street Address',
  };

  final List<_FieldUpdate> _updates = [];
  String? _selectedKey;
  final _valueController = TextEditingController();

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  String? _keyForLabel(String label) {
    for (final e in _editableFields.entries) {
      if (e.value == label) return e.key;
    }
    return null;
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

  void _addUpdate() {
    if (_selectedKey == null) {
      _snack('Please choose a field to update.');
      return;
    }
    if (_valueController.text.trim().isEmpty) {
      _snack('Please enter a new value.');
      return;
    }
    setState(() {
      _updates.add(_FieldUpdate(
        fieldName: _selectedKey!,
        displayName: _editableFields[_selectedKey!]!,
        requestedValue: _valueController.text.trim(),
      ));
      _selectedKey = null;
      _valueController.clear();
    });
  }

  void _removeUpdate(int index) => setState(() => _updates.removeAt(index));

  void _submit(BuildContext context) {
    if (_updates.isEmpty) return;
    FocusScope.of(context).unfocus();
    context.read<ProfileUpdateCubit>().submitUpdates(
          _updates
              .map((u) => {
                    'field_name': u.fieldName,
                    'requested_value': u.requestedValue,
                  })
              .toList(),
        );
  }

  Future<void> _showSuccess(int count) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            SizedBox(width: 10.w),
            Text('Request Submitted', style: AppTextStyles.h4),
          ],
        ),
        content: Text(
          '$count change request${count == 1 ? '' : 's'} sent for review. '
          "You'll be notified once the barangay updates your record.",
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text('OK', style: AppTextStyles.link),
          ),
        ],
      ),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: BlocConsumer<ProfileUpdateCubit, ProfileUpdateState>(
            listener: (context, state) {
              if (state.status == ProfileUpdateStatus.submitted) {
                _showSuccess(state.submittedCount);
              } else if (state.status == ProfileUpdateStatus.error) {
                _snack(state.errorMessage ?? 'Something went wrong.');
              }
            },
            builder: (context, state) {
              final submitting =
                  state.status == ProfileUpdateStatus.submitting;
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
                          _infoBanner(),
                          SizedBox(height: 20.h),
                          _formCard(submitting),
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
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.canPop()
                ? context.pop()
                : context.go(RoutePaths.profile),
            child: Icon(Icons.arrow_back_ios_new,
                size: 20.w, color: AppColors.black),
          ),
          SizedBox(width: 8.w),
          Text('Edit Profile', style: AppTextStyles.h4),
          const Spacer(),
          IconButton(
            tooltip: 'My requests',
            onPressed: () => context.push(RoutePaths.profileUpdateRequests),
            icon: Icon(Icons.history, size: 22.w, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _infoBanner() {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.primary, size: 20.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Changes are reviewed by the barangay before they take effect. '
              'Add each field you want to update, then submit.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(bool submitting) {
    // Only offer fields not already queued.
    final available = _editableFields.entries
        .where((e) => !_updates.any((u) => u.fieldName == e.key))
        .map((e) => e.value)
        .toList();
    final selectedLabel =
        _selectedKey == null ? null : _editableFields[_selectedKey!];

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
          AppDropdownField(
            // AppDropdownField seeds its FormField from `initialValue`, which
            // isn't reset by a parent rebuild. Re-key it whenever the queue
            // changes so the just-added field clears instead of leaving a stale
            // selection that no longer matches the (now shorter) options list.
            key: ValueKey('field-dd-${_updates.length}'),
            label: 'Field to update',
            hint: 'Select a field',
            value: selectedLabel,
            options: available,
            onChanged: (label) => setState(
                () => _selectedKey = label == null ? null : _keyForLabel(label)),
          ),
          if (_selectedKey != null) ...[
            SizedBox(height: 16.h),
            AppTextField(
              label: 'New value',
              hint: 'Enter the new ${_editableFields[_selectedKey!]!}',
              controller: _valueController,
              keyboardType: _selectedKey == 'email'
                  ? TextInputType.emailAddress
                  : _selectedKey == 'contact_number'
                      ? TextInputType.phone
                      : TextInputType.text,
            ),
          ],
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addUpdate,
              icon: Icon(Icons.add_circle_outline, size: 20.w),
              label: const Text('Add field'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
                textStyle: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (_updates.isNotEmpty) ...[
            SizedBox(height: 22.h),
            Text('Requested changes',
                style: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600)),
            SizedBox(height: 10.h),
            ..._updates.asMap().entries.map((entry) {
              final i = entry.key;
              final u = entry.value;
              return Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.displayName,
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600)),
                          SizedBox(height: 2.h),
                          Text(u.requestedValue,
                              style: AppTextStyles.bodyMedium),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: AppColors.error, size: 20.w),
                      onPressed: () => _removeUpdate(i),
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: 12.h),
            AppButton(
              text: 'Submit for review',
              icon: Icons.send_rounded,
              isLoading: submitting,
              onPressed: () => _submit(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _FieldUpdate {
  final String fieldName;
  final String displayName;
  final String requestedValue;

  _FieldUpdate({
    required this.fieldName,
    required this.displayName,
    required this.requestedValue,
  });
}
