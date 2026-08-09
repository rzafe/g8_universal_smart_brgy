import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/barangay_id_options.dart';
import '../cubit/barangay_id_cubit.dart';
import '../cubit/barangay_id_state.dart';

/// Step 3 — Identification Details.
class StepIdentificationDetails extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepIdentificationDetails({super.key, required this.formKey});

  @override
  State<StepIdentificationDetails> createState() =>
      _StepIdentificationDetailsState();
}

class _StepIdentificationDetailsState extends State<StepIdentificationDetails> {
  late final TextEditingController _occupation;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyNumber;

  @override
  void initState() {
    super.initState();
    final d = context.read<BarangayIdCubit>().state.data;
    _occupation = TextEditingController(text: d.occupation);
    _emergencyName = TextEditingController(text: d.emergencyContactName);
    _emergencyNumber = TextEditingController(text: d.emergencyContactNumber);
  }

  @override
  void dispose() {
    _occupation.dispose();
    _emergencyName.dispose();
    _emergencyNumber.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BarangayIdCubit>();
    final data = context.select((BarangayIdCubit c) => c.state.data);

    return BlocListener<BarangayIdCubit, BarangayIdState>(
      // Sync controllers if the profile autofill lands after this step builds.
      listenWhen: (prev, curr) => prev.data != curr.data,
      listener: (context, state) {
        final d = state.data;
        void sync(TextEditingController c, String value) {
          if (c.text != value) c.text = value;
        }

        sync(_occupation, d.occupation);
        sync(_emergencyName, d.emergencyContactName);
        sync(_emergencyNumber, d.emergencyContactNumber);
      },
      child: Form(
        key: widget.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Occupation',
              hint: 'e.g. Teacher, Student, Driver, Business Owner',
              controller: _occupation,
              validator: (v) => Validators.required(v, 'Occupation'),
              onChanged: (v) => cubit.update((d) => d.copyWith(occupation: v)),
            ),
            SizedBox(height: 16.h),
            AppDropdownField(
              label: 'Blood Type',
              hint: 'Select your blood type',
              value: data.bloodType,
              options: BarangayIdOptions.bloodTypes,
              validator: (v) => Validators.required(v, 'Blood type'),
              onChanged: (v) => cubit.update((d) => d.copyWith(bloodType: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Emergency Contact Name',
              hint: "Enter emergency contact's full name",
              controller: _emergencyName,
              validator: (v) =>
                  Validators.required(v, 'Emergency contact name'),
              onChanged: (v) =>
                  cubit.update((d) => d.copyWith(emergencyContactName: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Emergency Contact Number',
              hint: 'e.g. 09123456789',
              controller: _emergencyNumber,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (v) =>
                  Validators.mobile(v, 'Emergency contact number'),
              onChanged: (v) =>
                  cubit.update((d) => d.copyWith(emergencyContactNumber: v)),
            ),
            SizedBox(height: 16.h),
            AppDropdownField(
              label: 'Relationship to Emergency Contact',
              hint: 'Select relationship',
              value: data.emergencyRelationship,
              options: BarangayIdOptions.relationships,
              validator: (v) => Validators.required(v, 'Relationship'),
              onChanged: (v) =>
                  cubit.update((d) => d.copyWith(emergencyRelationship: v)),
            ),
          ],
        ),
      ),
    );
  }
}
