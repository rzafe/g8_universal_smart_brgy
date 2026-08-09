import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/barangay_id_options.dart';
import '../cubit/barangay_id_cubit.dart';
import '../cubit/barangay_id_state.dart';

/// Step 1 — Applicant Information.
class StepApplicantInfo extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepApplicantInfo({super.key, required this.formKey});

  @override
  State<StepApplicantInfo> createState() => _StepApplicantInfoState();
}

class _StepApplicantInfoState extends State<StepApplicantInfo> {
  late final TextEditingController _first;
  late final TextEditingController _middle;
  late final TextEditingController _last;
  late final TextEditingController _placeOfBirth;
  late final TextEditingController _nationality;
  late final TextEditingController _email;
  late final TextEditingController _contact;

  @override
  void initState() {
    super.initState();
    final d = context.read<BarangayIdCubit>().state.data;
    _first = TextEditingController(text: d.firstName);
    _middle = TextEditingController(text: d.middleName);
    _last = TextEditingController(text: d.lastName);
    _placeOfBirth = TextEditingController(text: d.placeOfBirth);
    _nationality = TextEditingController(text: d.nationality);
    _email = TextEditingController(text: d.email);
    _contact = TextEditingController(text: d.contactNumber);
  }

  @override
  void dispose() {
    _first.dispose();
    _middle.dispose();
    _last.dispose();
    _placeOfBirth.dispose();
    _nationality.dispose();
    _email.dispose();
    _contact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BarangayIdCubit>();
    final data = context.select((BarangayIdCubit c) => c.state.data);
    final lockedFields = context.select(
      (BarangayIdCubit c) => c.state.lockedFields,
    );

    // Fields autofilled from the logged-in resident's profile are locked
    // (read-only). Membership is captured once at autofill time.
    bool locked(String field) => lockedFields.contains(field);

    return BlocListener<BarangayIdCubit, BarangayIdState>(
      // The profile autofill resolves asynchronously — after these controllers
      // were seeded from the (then empty) draft. Push the arriving values into
      // their controllers so the prefilled text fields reflect them.
      listenWhen: (prev, curr) => prev.data != curr.data,
      listener: (context, state) {
        final d = state.data;
        void sync(TextEditingController c, String value) {
          if (c.text != value) c.text = value;
        }

        sync(_first, d.firstName);
        sync(_middle, d.middleName);
        sync(_last, d.lastName);
        sync(_placeOfBirth, d.placeOfBirth);
        sync(_nationality, d.nationality);
        sync(_email, d.email);
        sync(_contact, d.contactNumber);
      },
      child: Form(
        key: widget.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'First Name',
              hint: 'Enter your first name',
              controller: _first,
              validator: (v) => Validators.required(v, 'First name'),
              onChanged: (v) => cubit.update((d) => d.copyWith(firstName: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Middle Name (Optional)',
              hint: 'Enter your middle name',
              controller: _middle,
              onChanged: (v) => cubit.update((d) => d.copyWith(middleName: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Last Name',
              hint: 'Enter your last name',
              controller: _last,
              validator: (v) => Validators.required(v, 'Last name'),
              onChanged: (v) => cubit.update((d) => d.copyWith(lastName: v)),
            ),
            SizedBox(height: 16.h),
            AppDropdownField(
              label: 'Sex',
              hint: 'Select your sex',
              value: data.sex,
              options: BarangayIdOptions.sexes,
              validator: (v) => Validators.required(v, 'Sex'),
              onChanged: (v) => cubit.update((d) => d.copyWith(sex: v)),
            ),
            SizedBox(height: 16.h),
            AppDropdownField(
              label: 'Civil Status',
              hint: 'Select your civil status',
              value: data.civilStatus,
              options: BarangayIdOptions.civilStatuses,
              validator: (v) => Validators.required(v, 'Civil status'),
              onChanged: (v) => cubit.update((d) => d.copyWith(civilStatus: v)),
            ),
            SizedBox(height: 16.h),
            AppDateField(
              label: 'Date of Birth',
              hint: 'MM/DD/YYYY',
              value: data.dateOfBirth,
              validator: (v) => v == null ? 'Date of birth is required' : null,
              onChanged: (v) => cubit.update((d) => d.copyWith(dateOfBirth: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Place of Birth',
              hint: 'Enter your place of birth',
              controller: _placeOfBirth,
              validator: (v) => Validators.required(v, 'Place of birth'),
              onChanged: (v) =>
                  cubit.update((d) => d.copyWith(placeOfBirth: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Nationality',
              hint: 'Enter your nationality',
              controller: _nationality,
              validator: (v) => Validators.required(v, 'Nationality'),
              onChanged: (v) => cubit.update((d) => d.copyWith(nationality: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Email Address',
              hint: 'Enter your email address',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              enabled: !locked('email'),
              validator: (v) => Validators.required(v, 'Email address'),
              onChanged: (v) => cubit.update((d) => d.copyWith(email: v)),
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Contact Number',
              hint: 'e.g. 09123456789',
              controller: _contact,
              keyboardType: TextInputType.phone,
              enabled: !locked('contactNumber'),
              validator: (v) => Validators.required(v, 'Contact number'),
              onChanged: (v) =>
                  cubit.update((d) => d.copyWith(contactNumber: v)),
            ),
          ],
        ),
      ),
    );
  }
}
