import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_text_styles.dart';
import '../network/api_client.dart';
import 'app_button.dart';

/// Live face-match identity check. Captures a front-camera selfie and verifies
/// it against the resident's stored KYC photo via the backend
/// `verify_face_match` endpoint (AWS Rekognition).
///
/// Pops `true` when the face matches (caller may proceed), `false`/null
/// otherwise. Runs even for already-verified residents — it confirms the person
/// holding the phone is the verified account owner before a protected action
/// (requesting a document, applying for a Barangay ID).
class FaceGateView extends StatefulWidget {
  const FaceGateView({super.key});

  @override
  State<FaceGateView> createState() => _FaceGateViewState();
}

enum _Stage { intro, verifying, matched, mismatch }

class _FaceGateViewState extends State<FaceGateView> {
  _Stage _stage = _Stage.intro;
  String? _error;

  Future<void> _capture() async {
    setState(() => _error = null);
    final XFile? picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 70,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked == null || !mounted) return;
    await _verify(File(picked.path));
  }

  Future<void> _verify(File selfie) async {
    setState(() => _stage = _Stage.verifying);
    try {
      final res = await ApiClient().postMultipart(
        AppConfig.postPath,
        endpoint: 'verify_face_match',
        dbName: AppConfig.dbName,
        fields: const {},
        files: [
          MapEntry(
            'selfie',
            await MultipartFile.fromFile(selfie.path, filename: 'selfie.jpg'),
          ),
        ],
      );
      if (!mounted) return;
      if (res['status'] != true) {
        setState(() {
          _stage = _Stage.intro;
          _error = (res['message'] ?? 'Verification failed. Please try again.')
              .toString();
        });
        return;
      }
      final matched = res['match'] == true;
      setState(() {
        _stage = matched ? _Stage.matched : _Stage.mismatch;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.intro;
        _error = 'Something went wrong. Please check your connection and '
            'try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.grey700),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Text('Identity Check', style: AppTextStyles.h4),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: switch (_stage) {
            _Stage.intro => _buildIntro(),
            _Stage.verifying => _buildVerifying(),
            _Stage.matched => _buildResult(matched: true),
            _Stage.mismatch => _buildResult(matched: false),
          },
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Column(
      children: [
        SizedBox(height: 12.h),
        _iconBadge(Icons.face_retouching_natural_rounded, AppColors.accent),
        SizedBox(height: 20.h),
        Text(
          'Verify it’s really you',
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 8.h),
        Text(
          'Take a quick selfie so we can match it to your verified ID before '
          'you continue. Make sure your face is well lit and clearly visible.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
        ),
        if (_error != null) ...[
          SizedBox(height: 16.h),
          _errorBanner(_error!),
        ],
        const Spacer(),
        AppButton(
          text: 'Open Camera',
          icon: Icons.camera_alt_rounded,
          onPressed: _capture,
        ),
      ],
    );
  }

  Widget _buildVerifying() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          SizedBox(height: 20.h),
          Text(
            'Matching your face…',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6.h),
          Text(
            'This only takes a moment.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
          ),
        ],
      ),
    );
  }

  Widget _buildResult({required bool matched}) {
    final color = matched ? AppColors.success : AppColors.warning;
    return Column(
      children: [
        SizedBox(height: 12.h),
        _iconBadge(
          matched ? Icons.verified_rounded : Icons.error_outline_rounded,
          color,
        ),
        SizedBox(height: 20.h),
        Text(
          matched ? 'Identity confirmed' : 'Face didn’t match',
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 8.h),
        Text(
          matched
              ? 'Thanks! We’ve confirmed your identity. You can continue with '
                  'your request.'
              : 'The selfie didn’t match your verified ID, so we can’t continue. '
                  'Please make sure you’re in good lighting and try again.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
        ),
        const Spacer(),
        if (matched)
          AppButton(
            text: 'Continue',
            icon: Icons.arrow_forward_rounded,
            onPressed: () => Navigator.of(context).pop(true),
          )
        else ...[
          AppButton(
            text: 'Try Again',
            icon: Icons.refresh_rounded,
            onPressed: () => setState(() => _stage = _Stage.intro),
          ),
          SizedBox(height: 12.h),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(false),
            child: Container(
              height: 50.h,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Text(
                'Cancel',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.grey700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 88.w,
      height: 88.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
      ),
      child: Icon(icon, color: color, size: 44.w),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 18.w),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
