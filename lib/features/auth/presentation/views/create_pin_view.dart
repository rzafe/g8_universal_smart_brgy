import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';

/// "Create PIN" — lets the resident set a new PIN code (used by forgot-PIN
/// recovery to set a fresh MPIN once the OTP has been verified).
///
/// Wire [onSubmit] to persist the PIN (return `null` on success or an error
/// message); on success [onCompleted] fires for navigation. When [onSubmit] is
/// null the screen just calls [onCompleted] directly (UI-only behaviour).
class CreatePinView extends StatefulWidget {
  final ValueChanged<String>? onCompleted;
  final Future<String?> Function(String pin)? onSubmit;
  final VoidCallback? onBack;

  const CreatePinView({
    super.key,
    this.onCompleted,
    this.onSubmit,
    this.onBack,
  });

  @override
  State<CreatePinView> createState() => _CreatePinViewState();
}

class _CreatePinViewState extends State<CreatePinView> {
  final _pinController = TextEditingController();

  // True while the new PIN is being saved (shows a spinner, blocks re-entry).
  bool _saving = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _onCompleted(String pin) async {
    if (_saving) return;
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      widget.onCompleted?.call(pin);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final error = await onSubmit(pin);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      widget.onCompleted?.call(pin);
    } else {
      _showError(error);
      _pinController.clear();
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        variant: BackgroundVariant.topCorner,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Column(
              children: [
                SizedBox(height: 8.h),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left),
                      color: AppColors.primary,
                      onPressed: widget.onBack ??
                          () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                Image.asset(AppAssets.appLogo, width: 90.w),
                SizedBox(height: 200.h),
                Text(
                  'Create PIN',
                  style: AppTextStyles.h2.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Set PIN code for your account security',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.primary),
                ),
                SizedBox(height: 32.h),
                _pinField(context),
                SizedBox(height: 24.h),
                if (_saving)
                  SizedBox(
                    width: 24.w,
                    height: 24.w,
                    child: const CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                SizedBox(height: 16.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pinField(BuildContext context) {
    return PinCodeTextField(
      appContext: context,
      length: AppConfig.mpinLength,
      controller: _pinController,
      // This State owns _pinController and disposes it.
      autoDisposeControllers: false,
      keyboardType: TextInputType.number,
      obscureText: true,
      obscuringCharacter: '●',
      animationType: AnimationType.fade,
      enableActiveFill: true,
      backgroundColor: Colors.transparent,
      boxShadows: const [],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textStyle: AppTextStyles.h3.copyWith(color: AppColors.black),
      pinTheme: PinTheme(
        shape: PinCodeFieldShape.box,
        borderRadius: BorderRadius.circular(14),
        fieldHeight: 60.h,
        fieldWidth: 60.w,
        borderWidth: 1,
        // Flat light-grey boxes; the focused box gets a subtle primary outline.
        activeFillColor: AppColors.grey100,
        inactiveFillColor: AppColors.grey100,
        selectedFillColor: AppColors.grey100,
        activeColor: AppColors.grey200,
        inactiveColor: AppColors.grey200,
        selectedColor: AppColors.primary,
      ),
      enabled: !_saving,
      onChanged: (_) {},
      onCompleted: _onCompleted,
    );
  }
}
