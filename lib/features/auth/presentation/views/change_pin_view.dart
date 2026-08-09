import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';

/// "Change PIN" — settings screen reached after a verified change-PIN OTP.
/// Collects the resident's current PIN and their new PIN, then submits both.
///
/// Wire [onSubmit] to persist the change (return `null` on success or an
/// error message); on success [onCompleted] fires for navigation.
class ChangePinView extends StatefulWidget {
  final VoidCallback? onCompleted;
  final Future<String?> Function(String oldPin, String newPin)? onSubmit;
  final VoidCallback? onBack;

  const ChangePinView({
    super.key,
    this.onCompleted,
    this.onSubmit,
    this.onBack,
  });

  @override
  State<ChangePinView> createState() => _ChangePinViewState();
}

class _ChangePinViewState extends State<ChangePinView> {
  final _oldPinController = TextEditingController();
  final _newPinController = TextEditingController();

  String _oldPin = '';
  String _newPin = '';

  // True while the new PIN is being saved (shows a spinner, blocks re-entry).
  bool _saving = false;

  bool get _canSubmit =>
      !_saving &&
      _oldPin.length == AppConfig.mpinLength &&
      _newPin.length == AppConfig.mpinLength;

  @override
  void dispose() {
    _oldPinController.dispose();
    _newPinController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_canSubmit) return;
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      widget.onCompleted?.call();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final error = await onSubmit(_oldPin, _newPin);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      widget.onCompleted?.call();
    } else {
      _showError(error);
      _oldPinController.clear();
      _newPinController.clear();
      setState(() {
        _oldPin = '';
        _newPin = '';
      });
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
                SizedBox(height: 80.h),
                Text(
                  'Change PIN',
                  style: AppTextStyles.h2.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Enter your current PIN and choose a new one',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.primary),
                ),
                SizedBox(height: 32.h),
                _label('Current PIN'),
                SizedBox(height: 12.h),
                _pinField(
                  controller: _oldPinController,
                  onChanged: (v) => setState(() => _oldPin = v),
                ),
                SizedBox(height: 28.h),
                _label('New PIN'),
                SizedBox(height: 12.h),
                _pinField(
                  controller: _newPinController,
                  onChanged: (v) => setState(() => _newPin = v),
                ),
                SizedBox(height: 32.h),
                _submitButton(),
                SizedBox(height: 16.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
      ),
    );
  }

  Widget _pinField({
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) {
    return PinCodeTextField(
      appContext: context,
      length: AppConfig.mpinLength,
      controller: controller,
      // This State owns the controller and disposes it.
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
        fieldHeight: 52.h,
        fieldWidth: 48.w,
        borderWidth: 1,
        activeFillColor: AppColors.grey100,
        inactiveFillColor: AppColors.grey100,
        selectedFillColor: AppColors.grey100,
        activeColor: AppColors.grey200,
        inactiveColor: AppColors.grey200,
        selectedColor: AppColors.primary,
      ),
      enabled: !_saving,
      onChanged: onChanged,
      onCompleted: (_) {},
    );
  }

  Widget _submitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        onPressed: _canSubmit ? _onSubmit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.grey300,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _saving
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text('Change PIN', style: AppTextStyles.buttonText),
      ),
    );
  }
}
