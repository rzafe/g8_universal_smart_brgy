import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/certification_cubit.dart';

/// Step 3 — Residential Address.
class StepResidentialAddress extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepResidentialAddress({super.key, required this.formKey});

  @override
  State<StepResidentialAddress> createState() => _StepResidentialAddressState();
}

class _StepResidentialAddressState extends State<StepResidentialAddress> {
  late final TextEditingController _street;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CertificationCubit>();
    _street = TextEditingController(text: cubit.state.data.streetAddress);
    // Load region list (and any already-selected level's children) the first
    // time this step renders. No-op for levels already fetched.
    cubit.ensureAddressOptions();
  }

  @override
  void dispose() {
    _street.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CertificationCubit>();
    final state = context.watch<CertificationCubit>().state;
    final data = state.data;
    final loading = state.loadingLocations;

    // Lock the address fields that were autofilled from the logged-in
    // resident's profile (MYSELF flow). Membership is captured once at autofill
    // time, so a field the profile didn't provide stays editable.
    final lockedFields = state.lockedFields;
    bool locked(String field) => lockedFields.contains(field);

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppDropdownField(
            // Key on the selected value so a cascade reset (value -> null)
            // rebuilds a fresh FormField instead of holding a stale selection
            // that is no longer in `options`.
            key: ValueKey('region_${data.region}'),
            label: 'Region',
            hint: loading.contains('region')
                ? 'Loading regions…'
                : 'Select your region',
            value: data.region,
            options: state.regionOptions,
            enabled: !locked('region'),
            validator: (v) => Validators.required(v, 'Region'),
            onChanged: cubit.selectRegion,
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            key: ValueKey('province_${data.province}'),
            label: 'Province',
            hint: loading.contains('province')
                ? 'Loading provinces…'
                : 'Select your province',
            value: data.province,
            options: state.provinceOptions,
            enabled: !locked('province'),
            validator: (v) => Validators.required(v, 'Province'),
            onChanged: cubit.selectProvince,
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            key: ValueKey('city_${data.city}'),
            label: 'City/Municipality',
            hint: loading.contains('city')
                ? 'Loading cities…'
                : 'Select your city or municipality',
            value: data.city,
            options: state.cityOptions,
            enabled: !locked('city'),
            validator: (v) => Validators.required(v, 'City/Municipality'),
            onChanged: cubit.selectCity,
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            key: ValueKey('barangay_${data.barangay}'),
            label: 'Barangay',
            hint: loading.contains('barangay')
                ? 'Loading barangays…'
                : 'Select your barangay',
            value: data.barangay,
            options: state.barangayOptions,
            enabled: !locked('barangay'),
            validator: (v) => Validators.required(v, 'Barangay'),
            onChanged: cubit.selectBarangay,
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'House No. & Street Address',
            hint: 'Enter your house number and street',
            controller: _street,
            enabled: !locked('streetAddress'),
            validator: (v) => Validators.required(v, 'Street address'),
            onChanged: (v) => cubit.update((d) => d.copyWith(streetAddress: v)),
          ),
        ],
      ),
    );
  }
}
