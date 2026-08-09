import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme/app_colors.dart';
import '../../config/app_config.dart';

/// Styled text field with icon, validation, and password toggle.
class AppTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final bool obscureText;
  final IconData? prefixIcon;
  final Widget? prefixIconWidget;
  final Widget? suffix;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final void Function(String)? onChanged;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.prefixIcon,
    this.prefixIconWidget,
    this.suffix,
    this.maxLines = 1,
    this.inputFormatters,
    this.enabled = true,
    this.onChanged,
    this.focusNode,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    if (isIOS) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label.isNotEmpty) ...[
            Text(
              widget.label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.grey700,
              ),
            ),
            const SizedBox(height: 8),
          ],
          FormField<String>(
            initialValue: widget.controller?.text,
            validator: widget.validator,
            builder: (field) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CupertinoTextField(
                    controller: widget.controller,
                    keyboardType: widget.keyboardType,
                    obscureText: _obscure,
                    maxLines: widget.obscureText ? 1 : widget.maxLines,
                    inputFormatters: widget.inputFormatters,
                    enabled: widget.enabled,
                    onChanged: (val) {
                      field.didChange(val);
                      if (widget.onChanged != null) widget.onChanged!(val);
                    },
                    focusNode: widget.focusNode,
                    placeholder: widget.hint,
                    placeholderStyle: GoogleFonts.poppins(
                        color: AppColors.grey400, fontSize: 15),
                    style: GoogleFonts.poppins(
                        fontSize: 15, color: AppColors.black),
                    prefix: widget.prefixIconWidget ??
                        (widget.prefixIcon != null
                            ? Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: Icon(widget.prefixIcon,
                                    color: AppColors.grey500, size: 22),
                              )
                            : null),
                    suffix: widget.obscureText
                        ? CupertinoButton(
                            padding: EdgeInsets.zero,
                            child: Icon(
                              _obscure
                                  ? CupertinoIcons.eye_slash
                                  : CupertinoIcons.eye,
                              color: AppColors.grey500,
                              size: 22,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          )
                        : widget.suffix != null
                            ? Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: widget.suffix)
                            : null,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: widget.enabled
                          ? AppColors.grey50
                          : AppColors.grey100,
                      borderRadius:
                          BorderRadius.circular(AppConfig.borderRadius),
                      border: Border.all(
                        color: field.hasError
                            ? AppColors.error
                            : AppColors.grey200,
                        width: field.hasError ? 1.5 : 1.0,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(
            widget.label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.grey700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          obscureText: _obscure,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          onChanged: widget.onChanged,
          focusNode: widget.focusNode,
          style: GoogleFonts.poppins(
            fontSize: 15,
            color: AppColors.black,
          ),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIconWidget ??
                (widget.prefixIcon != null
                    ? Icon(widget.prefixIcon,
                        color: AppColors.grey500, size: 22)
                    : null),
            suffixIcon: widget.obscureText
                ? IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: AppColors.grey500,
                      size: 22,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  )
                : widget.suffix,
            filled: true,
            fillColor: widget.enabled ? AppColors.grey50 : AppColors.grey100,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              borderSide: BorderSide(color: AppColors.grey200, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
