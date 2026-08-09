import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../domain/entities/barangay_id_application.dart';
import '../cubit/barangay_id_cubit.dart';
import 'document_upload_tile.dart';

/// Step 4 — Verification Documents. Applicant Photo and Valid Government ID are
/// required; Proof of Residency and Birth Certificate are optional.
class StepVerificationDocuments extends StatelessWidget {
  const StepVerificationDocuments({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BarangayIdCubit>();
    final data = context.select((BarangayIdCubit c) => c.state.data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DocumentUploadTile(
          label: 'Applicant Photo',
          caption: 'Upload a recent 2x2 or passport-size photo',
          required: true,
          value: data.applicantPhoto,
          onPicked: (doc) =>
              cubit.setDocument(BarangayIdDocSlot.applicantPhoto, doc),
          onRemove: () =>
              cubit.setDocument(BarangayIdDocSlot.applicantPhoto, null),
        ),
        SizedBox(height: 20.h),
        DocumentUploadTile(
          label: 'Valid Government ID',
          caption: 'Upload a valid government-issued ID',
          required: true,
          value: data.governmentId,
          onPicked: (doc) =>
              cubit.setDocument(BarangayIdDocSlot.governmentId, doc),
          onRemove: () =>
              cubit.setDocument(BarangayIdDocSlot.governmentId, null),
        ),
        SizedBox(height: 20.h),
        DocumentUploadTile(
          label: 'Proof of Residency (Optional)',
          caption: 'Upload proof of residency',
          value: data.proofOfResidency,
          onPicked: (doc) =>
              cubit.setDocument(BarangayIdDocSlot.proofOfResidency, doc),
          onRemove: () =>
              cubit.setDocument(BarangayIdDocSlot.proofOfResidency, null),
        ),
        SizedBox(height: 20.h),
        DocumentUploadTile(
          label: 'Birth Certificate (Optional)',
          caption: 'Upload your birth certificate',
          value: data.birthCertificate,
          onPicked: (doc) =>
              cubit.setDocument(BarangayIdDocSlot.birthCertificate, doc),
          onRemove: () =>
              cubit.setDocument(BarangayIdDocSlot.birthCertificate, null),
        ),
      ],
    );
  }
}
