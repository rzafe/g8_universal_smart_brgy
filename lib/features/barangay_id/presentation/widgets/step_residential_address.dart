import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/barangay_id_cubit.dart';

/// Step 2 — Residential Address. Region → Province → City/Municipality →
/// Barangay are a cascading picker fed by the backend `get_locations`; Sitio
/// and House No./Street are free text.
class StepResidentialAddress extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepResidentialAddress({super.key, required this.formKey});

  @override
  State<StepResidentialAddress> createState() => _StepResidentialAddressState();
}

class _StepResidentialAddressState extends State<StepResidentialAddress> {
  late final TextEditingController _sitio;
  late final TextEditingController _street;
  late final TextEditingController _years;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<BarangayIdCubit>();
    final d = cubit.state.data;
    _sitio = TextEditingController(text: d.sitioPurok);
    _street = TextEditingController(text: d.streetAddress);
    _years = TextEditingController(text: d.yearsOfResidency);
    // Load the region list (and any already-selected level's children) the
    // first time this step renders. No-op for levels already fetched.
    cubit.ensureAddressOptions();
  }

  @override
  void dispose() {
    _sitio.dispose();
    _street.dispose();
    _years.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BarangayIdCubit>();
    final state = context.watch<BarangayIdCubit>().state;
    final data = state.data;
    final loading = state.loadingLocations;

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
            validator: (v) => Validators.required(v, 'Barangay'),
            onChanged: cubit.selectBarangay,
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Sitio/Purok/Subdivision',
            hint: 'Enter Sitio/Purok/Subdivision',
            controller: _sitio,
            validator: (v) => Validators.required(v, 'Sitio/Purok/Subdivision'),
            onChanged: (v) => cubit.update((d) => d.copyWith(sitioPurok: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'House No. & Street Address',
            hint: 'Enter your house number and street',
            controller: _street,
            validator: (v) => Validators.required(v, 'Street address'),
            onChanged: (v) => cubit.update((d) => d.copyWith(streetAddress: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Years of Residency',
            hint: 'e.g. 10',
            controller: _years,
            keyboardType: TextInputType.number,
            validator: (v) => Validators.required(v, 'Years of residency'),
            onChanged: (v) =>
                cubit.update((d) => d.copyWith(yearsOfResidency: v)),
          ),
        ],
      ),
    );
  }
}
