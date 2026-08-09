import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/kyc_cubit.dart';

/// Step 2 — Address. Region → Province → Municipality → Barangay cascade plus
/// the residence number. The resident selects/verifies each level in turn.
class StepKycAddress extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepKycAddress({super.key, required this.formKey});

  @override
  State<StepKycAddress> createState() => _StepKycAddressState();
}

class _StepKycAddressState extends State<StepKycAddress> {
  late final TextEditingController _residence;

  @override
  void initState() {
    super.initState();
    _residence = TextEditingController(
        text: context.read<KycCubit>().state.data.residenceNumber);
  }

  @override
  void dispose() {
    _residence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<KycCubit>();
    final state = context.watch<KycCubit>().state;
    final d = state.data;

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _addressDropdown(
            label: 'Region',
            hint: 'Select Region',
            value: d.region,
            options: state.regionOptions,
            loading: state.loadingLocations.contains('region'),
            onChanged: cubit.selectRegion,
          ),
          SizedBox(height: 16.h),
          _addressDropdown(
            label: 'Province',
            hint: 'Select Province',
            value: d.province,
            options: state.provinceOptions,
            loading: state.loadingLocations.contains('province'),
            enabled: (d.region?.isNotEmpty ?? false),
            onChanged: cubit.selectProvince,
          ),
          SizedBox(height: 16.h),
          _addressDropdown(
            label: 'Municipality',
            hint: 'Select Municipality',
            value: d.municipality,
            options: state.municipalityOptions,
            loading: state.loadingLocations.contains('municipality'),
            enabled: (d.province?.isNotEmpty ?? false),
            onChanged: cubit.selectMunicipality,
          ),
          SizedBox(height: 16.h),
          _addressDropdown(
            label: 'Barangay',
            hint: 'Select Barangay',
            value: d.barangay,
            options: state.barangayOptions,
            loading: state.loadingLocations.contains('barangay'),
            enabled: (d.municipality?.isNotEmpty ?? false),
            onChanged: cubit.selectBarangay,
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Residence Number',
            hint: 'House Number, Street Name',
            controller: _residence,
            validator: (v) => Validators.required(v, 'Residence number'),
            onChanged: (v) => cubit.update((d) => d.copyWith(residenceNumber: v)),
          ),
        ],
      ),
    );
  }

  /// Address-cascade dropdown. While a level is loading its hint reads
  /// "Loading…"; a disabled level (no parent chosen yet) shows its hint and
  /// can't be opened.
  Widget _addressDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    bool loading = false,
    bool enabled = true,
  }) {
    // A selected value that isn't in the (not-yet-loaded) option list would
    // assert in DropdownButtonFormField, so include it defensively.
    final items = {
      ...options,
      if (value != null && value.isNotEmpty) value,
    }.toList();
    return AppDropdownField(
      label: label,
      hint: loading ? 'Loading…' : hint,
      value: value,
      options: items,
      enabled: enabled && !loading,
      onChanged: onChanged,
      validator: (v) =>
          (v == null || v.isEmpty) ? 'Please select a $label' : null,
    );
  }
}
