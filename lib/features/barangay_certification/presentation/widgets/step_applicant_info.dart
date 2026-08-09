import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/certification_options.dart';
import '../cubit/certification_cubit.dart';

/// Step 2 — Applicant Information.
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
  late final TextEditingController _email;
  late final TextEditingController _contact;

  @override
  void initState() {
    super.initState();
    final d = context.read<CertificationCubit>().state.data;
    _first = TextEditingController(text: d.firstName);
    _middle = TextEditingController(text: d.middleName);
    _last = TextEditingController(text: d.lastName);
    _placeOfBirth = TextEditingController(text: d.placeOfBirth);
    _email = TextEditingController(text: d.email);
    _contact = TextEditingController(text: d.contactNumber);
  }

  @override
  void dispose() {
    _first.dispose();
    _middle.dispose();
    _last.dispose();
    _placeOfBirth.dispose();
    _email.dispose();
    _contact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CertificationCubit>();
    final data = context.select((CertificationCubit c) => c.state.data);
    final lockedFields =
        context.select((CertificationCubit c) => c.state.lockedFields);

    // Lock the fields that were autofilled from the logged-in resident's
    // profile (MYSELF flow). Membership is captured once at autofill time, so a
    // field left blank by the profile stays editable — and typing into it never
    // locks it back.
    bool locked(String field) => lockedFields.contains(field);

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppDropdownField(
            label: 'Relationship to Applicant',
            hint: 'Select your relationship',
            value: data.relationship,
            options: CertificationOptions.relationships,
            enabled: !locked('relationship'),
            validator: (v) => Validators.required(v, 'Relationship'),
            onChanged: (v) => cubit.update((d) => d.copyWith(relationship: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'First Name',
            hint: 'Enter your first name',
            controller: _first,
            enabled: !locked('firstName'),
            validator: (v) => Validators.required(v, 'First name'),
            onChanged: (v) => cubit.update((d) => d.copyWith(firstName: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Middle Name (Optional)',
            hint: 'Enter your middle name',
            controller: _middle,
            enabled: !locked('middleName'),
            onChanged: (v) => cubit.update((d) => d.copyWith(middleName: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Last Name',
            hint: 'Enter your last name',
            controller: _last,
            enabled: !locked('lastName'),
            validator: (v) => Validators.required(v, 'Last name'),
            onChanged: (v) => cubit.update((d) => d.copyWith(lastName: v)),
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            label: 'Sex',
            hint: 'Select your sex',
            value: data.sex,
            options: CertificationOptions.sexes,
            enabled: !locked('sex'),
            validator: (v) => Validators.required(v, 'Sex'),
            onChanged: (v) => cubit.update((d) => d.copyWith(sex: v)),
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            label: 'Civil Status',
            hint: 'Select your civil status',
            value: data.civilStatus,
            options: CertificationOptions.civilStatuses,
            enabled: !locked('civilStatus'),
            validator: (v) => Validators.required(v, 'Civil status'),
            onChanged: (v) => cubit.update((d) => d.copyWith(civilStatus: v)),
          ),
          SizedBox(height: 16.h),
          AppDateField(
            label: 'Date of Birth',
            hint: 'MM/DD/YYYY',
            value: data.dateOfBirth,
            enabled: !locked('dateOfBirth'),
            validator: (v) => v == null ? 'Date of birth is required' : null,
            onChanged: (v) => cubit.update((d) => d.copyWith(dateOfBirth: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Place of Birth',
            hint: 'Enter your place of birth',
            controller: _placeOfBirth,
            enabled: !locked('placeOfBirth'),
            validator: (v) => Validators.required(v, 'Place of birth'),
            onChanged: (v) => cubit.update((d) => d.copyWith(placeOfBirth: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Email Address',
            hint: 'Enter your email address',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            enabled: !locked('email'),
            validator: Validators.email,
            onChanged: (v) => cubit.update((d) => d.copyWith(email: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Contact Number',
            hint: 'e.g. 09123456789',
            controller: _contact,
            keyboardType: TextInputType.phone,
            enabled: !locked('contactNumber'),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            validator: (v) => Validators.mobile(v, 'Contact number'),
            onChanged: (v) => cubit.update((d) => d.copyWith(contactNumber: v)),
          ),
        ],
      ),
    );
  }
}
