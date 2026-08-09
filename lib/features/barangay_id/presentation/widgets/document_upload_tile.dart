import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/barangay_id_application.dart';

/// A tap-to-pick verification-document tile. Idle state shows a dashed-style
/// upload prompt; once an image is picked it shows a thumbnail, filename, and a
/// remove button. Picking is backed by [ImagePicker] (camera or gallery).
class DocumentUploadTile extends StatelessWidget {
  final String label;
  final String caption;
  final bool required;
  final UploadedDoc? value;
  final ValueChanged<UploadedDoc> onPicked;
  final VoidCallback onRemove;

  const DocumentUploadTile({
    super.key,
    required this.label,
    required this.caption,
    required this.value,
    required this.onPicked,
    required this.onRemove,
    this.required = false,
  });

  Future<void> _pick(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 12.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 8.h),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.primary,
              ),
              title: Text('Take a photo', style: AppTextStyles.bodyMedium),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                'Choose from gallery',
                style: AppTextStyles.bodyMedium,
              ),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );

    if (source == null) return;

    // Downscale + compress at pick time. API Gateway caps the request body at
    // 10 MB (and Lambda proxy base64-encodes it, ~33% larger), so full-res phone
    // photos would 413. 1600px @ q70 keeps each ID image well under ~1 MB while
    // staying legible.
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked == null) return;
    onPicked(UploadedDoc(path: picked.path, name: picked.name));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.grey700),
            children: required
                ? [
                    TextSpan(
                      text: ' *',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ]
                : null,
          ),
        ),
        SizedBox(height: 8.h),
        value == null ? _idle(context) : _filled(context),
      ],
    );
  }

  Widget _idle(BuildContext context) {
    return GestureDetector(
      onTap: () => _pick(context),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 28.h),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppConfig.borderRadius),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              color: AppColors.grey500,
              size: 28.w,
            ),
            SizedBox(height: 8.h),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filled(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        border: Border.all(color: AppColors.primary, width: 1.2),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: Image.file(
              File(value!.path),
              width: 52.w,
              height: 52.w,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 52.w,
                height: 52.w,
                color: AppColors.grey200,
                child: const Icon(
                  Icons.image_outlined,
                  color: AppColors.grey500,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 14.w,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      'Uploaded',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              color: AppColors.grey600,
              size: 20.w,
            ),
            splashRadius: 20.r,
          ),
        ],
      ),
    );
  }
}
