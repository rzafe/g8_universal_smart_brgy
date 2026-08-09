import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/certification_options.dart';
import '../cubit/certification_cubit.dart';

/// Step 1 — Request Details.
class StepRequestDetails extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepRequestDetails({super.key, required this.formKey});

  @override
  State<StepRequestDetails> createState() => _StepRequestDetailsState();
}

class _StepRequestDetailsState extends State<StepRequestDetails> {
  late final TextEditingController _years;

  @override
  void initState() {
    super.initState();
    final data = context.read<CertificationCubit>().state.data;
    _years = TextEditingController(text: data.yearsOfResidency);
  }

  @override
  void dispose() {
    _years.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CertificationCubit>();
    final data = context.select((CertificationCubit c) => c.state.data);

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppDropdownField(
            label: 'Are you requesting for others?',
            hint: 'Choose requester type',
            value: data.requesterType,
            options: CertificationOptions.requesterTypes,
            validator: (v) => Validators.required(v, 'Requester type'),
            // Selecting MYSELF prefills the Applicant Information step from the
            // logged-in resident's profile; any other choice clears it.
            onChanged: cubit.setRequesterType,
          ),
          SizedBox(height: 18.h),
          AppDropdownField(
            label: 'What is the purpose of obtaining this certificate?',
            hint: 'Select a purpose',
            value: data.purpose,
            options: CertificationOptions.purposes,
            validator: (v) => Validators.required(v, 'Purpose'),
            onChanged: (v) => cubit.update((d) => d.copyWith(purpose: v)),
          ),
          SizedBox(height: 18.h),
          AppTextField(
            label: 'Years of Residency',
            hint: 'e.g. 10',
            controller: _years,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) => Validators.required(v, 'Years of residency'),
            onChanged: (v) => cubit.update((d) => d.copyWith(yearsOfResidency: v)),
          ),
        ],
      ),
    );
  }
}
