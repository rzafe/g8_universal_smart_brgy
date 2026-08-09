import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../domain/entities/document_type.dart';

/// A single pastel request-document card: label bottom-left, arrow chip top-right.
class DocumentCard extends StatelessWidget {
  final DocumentType document;
  final VoidCallback onTap;

  const DocumentCard({
    super.key,
    required this.document,
    required this.onTap,
  });

  ({Color bg, Color label}) get _colors => switch (document.tint) {
        DocumentTint.peach =>
          (bg: AppColors.cardPeach, label: AppColors.cardPeachLabel),
        DocumentTint.blue =>
          (bg: AppColors.cardBlue, label: AppColors.cardBlueLabel),
        DocumentTint.pink =>
          (bg: AppColors.cardPink, label: AppColors.cardPinkLabel),
        DocumentTint.green =>
          (bg: AppColors.cardGreen, label: AppColors.cardGreenLabel),
      };

  @override
  Widget build(BuildContext context) {
    final c = _colors;
    final radius = BorderRadius.circular(16.r);
    return Material(
      color: c.bg,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    document.icon,
                    width: 42.w,
                    height: 42.w,
                    color: c.label,
                  ),
                  const Spacer(),
                  Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_outward,
                        size: 16.w, color: c.label),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                document.label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: c.label,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
