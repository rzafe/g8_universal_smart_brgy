import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/kyc_options.dart';
import '../cubit/kyc_cubit.dart';

/// Step 1 — Personal Information.
class StepKycPersonal extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepKycPersonal({super.key, required this.formKey});

  @override
  State<StepKycPersonal> createState() => _StepKycPersonalState();
}

class _StepKycPersonalState extends State<StepKycPersonal> {
  late final TextEditingController _first;
  late final TextEditingController _middle;
  late final TextEditingController _last;
  late final TextEditingController _mobile;
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    final d = context.read<KycCubit>().state.data;
    _first = TextEditingController(text: d.firstName);
    _middle = TextEditingController(text: d.middleName);
    _last = TextEditingController(text: d.lastName);
    _mobile = TextEditingController(text: d.mobileNumber);
    _email = TextEditingController(text: d.email);
  }

  @override
  void dispose() {
    _first.dispose();
    _middle.dispose();
    _last.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<KycCubit>();
    final data = context.select((KycCubit c) => c.state.data);

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'First Name',
            hint: 'Enter your first name',
            controller: _first,
            validator: (v) => Validators.name(v, 'First name'),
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
            validator: (v) => Validators.name(v, 'Last name'),
            onChanged: (v) => cubit.update((d) => d.copyWith(lastName: v)),
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            label: 'Suffix',
            hint: 'e.g., Jr., Sr., III',
            value: data.suffix,
            options: KycOptions.suffixes,
            onChanged: (v) => cubit.update((d) => d.copyWith(suffix: v)),
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            label: 'Sex',
            hint: 'Select Gender',
            value: data.sex,
            options: KycOptions.sexes,
            validator: (v) => Validators.required(v, 'Sex'),
            onChanged: (v) => cubit.update((d) => d.copyWith(sex: v)),
          ),
          SizedBox(height: 16.h),
          AppDropdownField(
            label: 'Civil Status',
            hint: 'Select Civil Status',
            value: data.civilStatus,
            options: KycOptions.civilStatuses,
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
            label: 'Mobile Number',
            hint: '09XXXXXXXXX',
            controller: _mobile,
            keyboardType: TextInputType.phone,
            validator: Validators.mobile,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            onChanged: (v) => cubit.update((d) => d.copyWith(mobileNumber: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Email Address',
            hint: 'name@example.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
            onChanged: (v) => cubit.update((d) => d.copyWith(email: v)),
          ),
        ],
      ),
    );
  }
}
