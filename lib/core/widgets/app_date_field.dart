import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme/app_colors.dart';
import '../../config/app_config.dart';

/// Read-only tappable field that opens a date picker and shows MM/DD/YYYY.
class AppDateField extends StatelessWidget {
  final String label;
  final String? hint;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? Function(DateTime?)? validator;
  final bool enabled;

  const AppDateField({
    super.key,
    required this.label,
    required this.onChanged,
    this.hint,
    this.value,
    this.validator,
    this.enabled = true,
  });

  static String format(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.month)}/${two(d.day)}/${d.year}';
  }

  Future<DateTime?> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime(now.year - 18),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) onChanged(picked);
    return picked;
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppConfig.borderRadius);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.grey700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        FormField<DateTime>(
          initialValue: value,
          validator: validator,
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: radius,
                  // A disabled field shows its value but can't open the picker.
                  onTap: !enabled
                      ? null
                      : () async {
                    // Use the value returned by the picker, not the captured
                    // `value` prop — this is a StatelessWidget, so after
                    // onChanged() rebuilds the parent the closure still holds
                    // the stale (pre-pick) value, which would leave the
                    // FormField's internal state null and fire a false
                    // "required" error despite a date being shown.
                    final picked = await _pick(context);
                    if (picked != null) field.didChange(picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: enabled ? AppColors.grey50 : AppColors.grey100,
                      prefixIcon: const Icon(Icons.calendar_today_rounded,
                          color: AppColors.grey500, size: 20),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      border: OutlineInputBorder(
                          borderRadius: radius, borderSide: BorderSide.none),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: radius,
                        borderSide: BorderSide(
                          color: field.hasError
                              ? AppColors.error
                              : AppColors.grey200,
                          width: field.hasError ? 1.5 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      value != null ? format(value!) : (hint ?? 'MM/DD/YYYY'),
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color:
                            value != null ? AppColors.black : AppColors.grey400,
                      ),
                    ),
                  ),
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text(
                      field.errorText ?? '',
                      style: GoogleFonts.poppins(
                          color: AppColors.error, fontSize: 12),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
