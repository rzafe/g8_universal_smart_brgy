import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/kyc_application.dart';
import '../../domain/entities/kyc_options.dart';
import '../cubit/kyc_cubit.dart';
import '../views/kyc_camera_view.dart';
import 'kyc_upload_tile.dart';

/// Step 3 — Account Information. The resident captures their Government ID front
/// (required), Government ID back (optional), and a live face selfie (required)
/// with the guided camera; ID type and number describe the captured ID.
class StepKycAccount extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  const StepKycAccount({super.key, required this.formKey});

  @override
  State<StepKycAccount> createState() => _StepKycAccountState();
}

class _StepKycAccountState extends State<StepKycAccount> {
  late final TextEditingController _idNumber;

  @override
  void initState() {
    super.initState();
    _idNumber = TextEditingController(
        text: context.read<KycCubit>().state.data.govIdNumber);
  }

  @override
  void dispose() {
    _idNumber.dispose();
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
          KycUploadTile(
            label: 'Government ID (Front)',
            caption: 'Tap to capture the front of your valid government ID',
            required: true,
            captureMode: KycCaptureMode.idFront,
            value: data.govIdFront,
            onPicked: (doc) => cubit.setDocument(KycDocSlot.govIdFront, doc),
            onRemove: () => cubit.setDocument(KycDocSlot.govIdFront, null),
          ),
          SizedBox(height: 20.h),
          KycUploadTile(
            label: 'Government ID (Back)',
            caption: 'Optional — tap to capture the back of your ID',
            captureMode: KycCaptureMode.idBack,
            value: data.govIdBack,
            onPicked: (doc) => cubit.setDocument(KycDocSlot.govIdBack, doc),
            onRemove: () => cubit.setDocument(KycDocSlot.govIdBack, null),
          ),
          SizedBox(height: 20.h),
          AppDropdownField(
            label: 'ID Type',
            hint: 'Select ID Type',
            value: data.govIdType,
            options: KycOptions.idTypes,
            validator: (v) => Validators.required(v, 'ID type'),
            onChanged: (v) => cubit.update((d) => d.copyWith(govIdType: v)),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'ID Number',
            hint: 'Enter ID Number',
            controller: _idNumber,
            validator: (v) => Validators.required(v, 'ID number'),
            onChanged: (v) => cubit.update((d) => d.copyWith(govIdNumber: v)),
          ),
          SizedBox(height: 20.h),
          KycUploadTile(
            label: 'Face Verification',
            caption: 'Tap to take a live selfie to verify your identity',
            required: true,
            captureMode: KycCaptureMode.face,
            value: data.facePicture,
            onPicked: (doc) => cubit.setDocument(KycDocSlot.facePicture, doc),
            onRemove: () => cubit.setDocument(KycDocSlot.facePicture, null),
          ),
        ],
      ),
    );
  }
}
