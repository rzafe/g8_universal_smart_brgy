import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';

/// "6-Digit Code" — OTP entry screen. The resident types the verification code
/// sent to their chosen channel, with a resend countdown beneath the boxes.
///
/// UI only: wire [onCompleted] to verify the code, [onResend] to re-request it,
/// and [onBack] to override the default pop.
class OtpCodeView extends StatefulWidget {
  /// Called with the entered code after [onVerify] succeeds (or immediately,
  /// when [onVerify] is null). Use this to navigate forward.
  final ValueChanged<String>? onCompleted;

  /// Verifies the entered [code] against the backend. Return `null` on success
  /// or an error message to surface. When null, the screen skips verification
  /// and calls [onCompleted] directly (legacy/UI-only behaviour).
  final Future<String?> Function(String code)? onVerify;

  final VoidCallback? onResend;
  final VoidCallback? onBack;

  /// Seconds before "Resend code" becomes available (5 minutes).
  final int resendSeconds;

  const OtpCodeView({
    super.key,
    this.onCompleted,
    this.onVerify,
    this.onResend,
    this.onBack,
    this.resendSeconds = 300,
  });

  @override
  State<OtpCodeView> createState() => _OtpCodeViewState();
}

class _OtpCodeViewState extends State<OtpCodeView> {
  static const int _codeLength = 6;
  final _codeController = TextEditingController();

  // True while a code is being verified (shows a spinner, blocks re-entry).
  bool _verifying = false;

  Timer? _timer;
  late int _remaining;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _remaining = widget.resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining <= 1) {
        t.cancel();
        setState(() => _remaining = 0);
      } else {
        setState(() => _remaining--);
      }
    });
  }

  void _onResend() {
    if (_remaining > 0 || _verifying) return;
    widget.onResend?.call();
    _startCountdown();
  }

  Future<void> _onCompleted(String code) async {
    if (_verifying) return;
    final onVerify = widget.onVerify;
    if (onVerify == null) {
      widget.onCompleted?.call(code);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _verifying = true);
    final error = await onVerify(code);
    if (!mounted) return;
    setState(() => _verifying = false);
    if (error == null) {
      widget.onCompleted?.call(code);
    } else {
      _showError(error);
      _codeController.clear();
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

  String get _formatted {
    final m = (_remaining ~/ 60).toString();
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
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
                  '6-Digit Code',
                  style: AppTextStyles.h2.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  "Please enter the code we've sent",
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.primary),
                ),
                SizedBox(height: 32.h),
                _codeField(context),
                SizedBox(height: 28.h),
                if (_verifying)
                  SizedBox(
                    width: 24.w,
                    height: 24.w,
                    child: const CircularProgressIndicator(strokeWidth: 2.4),
                  )
                else
                  _resendText(),
                SizedBox(height: 40.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _codeField(BuildContext context) {
    return PinCodeTextField(
      appContext: context,
      length: _codeLength,
      controller: _codeController,
      // This State owns _codeController and disposes it.
      autoDisposeControllers: false,
      keyboardType: TextInputType.number,
      animationType: AnimationType.fade,
      enableActiveFill: true,
      backgroundColor: Colors.transparent,
      boxShadows: const [],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textStyle: AppTextStyles.h4.copyWith(color: AppColors.black),
      pinTheme: PinTheme(
        shape: PinCodeFieldShape.box,
        borderRadius: BorderRadius.circular(12),
        fieldHeight: 52.h,
        fieldWidth: 46.w,
        borderWidth: 1,
        // Flat light-grey boxes; the focused box gets a subtle primary outline.
        activeFillColor: AppColors.grey100,
        inactiveFillColor: AppColors.grey100,
        selectedFillColor: AppColors.grey100,
        activeColor: AppColors.grey200,
        inactiveColor: AppColors.grey200,
        selectedColor: AppColors.primary,
      ),
      enabled: !_verifying,
      onChanged: (_) {},
      onCompleted: _onCompleted,
    );
  }

  Widget _resendText() {
    if (_remaining > 0) {
      return Text(
        'Resend code in $_formatted',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
      );
    }
    return GestureDetector(
      onTap: _onResend,
      child: Text.rich(
        TextSpan(
          text: "Didn't get a code? ",
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey600),
          children: [
            TextSpan(
              text: 'Resend',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
