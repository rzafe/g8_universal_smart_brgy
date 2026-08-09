import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../config/app_config.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';

/// Which channel the resident chose on the OTP-destination screen. Drives
/// whether this screen asks for a mobile number or an email address.
enum OtpChannel { sms, email }

/// "Reset PIN" — validates the resident's registered mobile number (SMS) or
/// email address (Email) before sending a reset/verification code.
///
/// UI only: wire [onNext] (receives the normalized 11-digit `09XXXXXXXXX`
/// number for SMS, or the trimmed email for Email) to the reset flow, and
/// [onBack] to override the default pop.
class ValidateMobileView extends StatefulWidget {
  /// Called with the validated identifier once the OTP has been sent
  /// successfully (or immediately, when [onSubmit] is null).
  final ValueChanged<String>? onNext;
  final VoidCallback? onBack;

  /// Sends the OTP for the entered [identifier]. Return `null` on success or an
  /// error message to surface. When null, the screen skips sending and calls
  /// [onNext] directly (legacy/UI-only behaviour).
  final Future<String?> Function(String identifier)? onSubmit;

  /// SMS asks for a mobile number; Email asks for an email address.
  final OtpChannel channel;

  /// Which flow this screen serves — `'signup'` or `'forgotPin'`. Drives the
  /// heading: "Sign Up" for sign-up, "Reset PIN" for PIN recovery.
  final String? flow;

  const ValidateMobileView({
    super.key,
    this.onNext,
    this.onBack,
    this.onSubmit,
    this.channel = OtpChannel.sms,
    this.flow,
  });

  @override
  State<ValidateMobileView> createState() => _ValidateMobileViewState();
}

class _ValidateMobileViewState extends State<ValidateMobileView> {
  final _formKey = GlobalKey<FormState>();
  // Holds the mobile number (SMS) or the email address (Email).
  final _mobileController = TextEditingController();

  // True while an OTP is being sent (disables the button, shows a spinner).
  bool _submitting = false;

  bool get _isEmail => widget.channel == OtpChannel.email;

  /// Heading: "Sign Up" for the sign-up flow, "Reset PIN" for PIN recovery.
  String get _title => widget.flow == 'signup' ? 'Sign Up' : 'Reset PIN';

  @override
  void initState() {
    super.initState();
    // Rebuild so the clear (×) button shows/hides with the field's contents.
    _mobileController.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _mobileController
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  /// Bare digits typed, with any +63 / leading-0 prefix stripped so what's left
  /// is the 10-digit national number (9XXXXXXXXX).
  String get _localDigits {
    var d = _mobileController.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('63')) d = d.substring(2);
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  /// The identifier: the 11-digit mobile number (`09XXXXXXXXX`).
  String get _mobileNumber => '0$_localDigits';

  String? _validateMobile(String? _) {
    final d = _localDigits;
    if (d.isEmpty) return 'Mobile number is required';
    if (!RegExp(r'^9\d{9}$').hasMatch(d)) return 'Enter a valid mobile number';
    return null;
  }

  String? _validateEmail(String? _) {
    final v = _mobileController.text.trim();
    if (v.isEmpty) return 'Email is required';
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    return null;
  }

  Future<void> _onNext() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final identifier =
        _isEmail ? _mobileController.text.trim() : _mobileNumber;

    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      widget.onNext?.call(identifier);
      return;
    }

    setState(() => _submitting = true);
    final error = await onSubmit(identifier);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (error == null) {
      widget.onNext?.call(identifier);
    } else {
      _showError(error);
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
            child: Form(
              key: _formKey,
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
                    _title,
                    style: AppTextStyles.h2.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _isEmail
                        ? 'Enter your registered email'
                        : 'Enter your registered phone number',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.primary),
                  ),
                  SizedBox(height: 32.h),
                  _isEmail ? _emailBox() : _phoneRow(),
                  SizedBox(height: 28.h),
                  _nextButton(),
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────── Email field ───────────────
  Widget _emailBox() {
    final hasText = _mobileController.text.isNotEmpty;
    return FormField<String>(
      validator: _validateEmail,
      builder: (field) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Email', style: _miniLabelStyle()),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _mobileController,
                          keyboardType: TextInputType.emailAddress,
                          onChanged: field.didChange,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            color: AppColors.black,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            filled: false,
                            hintText: 'juan.delacruz@email.com',
                            hintStyle: GoogleFonts.poppins(
                              color: AppColors.grey400,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      if (hasText)
                        GestureDetector(
                          onTap: () => _mobileController.clear(),
                          child: Icon(Icons.close_rounded,
                              size: 20.sp, color: AppColors.grey500),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (field.hasError)
              Padding(
                padding: EdgeInsets.only(top: 6.h, left: 4.w),
                child: Text(
                  field.errorText ?? '',
                  style:
                      GoogleFonts.poppins(color: AppColors.error, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  // ─────────────── Phone number row (Code + Mobile) ───────────────
  Widget _phoneRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _codeBox(),
        SizedBox(width: 12.w),
        Expanded(child: _mobileBox()),
      ],
    );
  }

  Widget _codeBox() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Code', style: _miniLabelStyle()),
          SizedBox(height: 2.5.h),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🇵🇭', style: TextStyle(fontSize: 16.sp)),
              SizedBox(width: 6.w),
              Text(
                '+63',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  color: AppColors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mobileBox() {
    final hasText = _mobileController.text.isNotEmpty;
    return FormField<String>(
      validator: _validateMobile,
      builder: (field) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: BorderRadius.circular(AppConfig.borderRadius),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mobile Number', style: _miniLabelStyle()),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _mobileController,
                          keyboardType: TextInputType.phone,
                          onChanged: (v) {
                            field.didChange(v);
                            if (_validateMobile(null) == null) {
                              FocusScope.of(context).unfocus();
                            }
                          },
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            color: AppColors.black,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            filled: false,
                            hintText: '99 9567 3298',
                            hintStyle: GoogleFonts.poppins(
                              color: AppColors.grey400,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      if (hasText)
                        GestureDetector(
                          onTap: () => _mobileController.clear(),
                          child: Icon(Icons.close_rounded,
                              size: 20.sp, color: AppColors.grey500),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (field.hasError)
              Padding(
                padding: EdgeInsets.only(top: 6.h, left: 4.w),
                child: Text(
                  field.errorText ?? '',
                  style:
                      GoogleFonts.poppins(color: AppColors.error, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _nextButton() {
    return GestureDetector(
      onTap: _submitting ? null : _onNext,
      child: Container(
        width: double.infinity,
        height: AppConfig.buttonHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppConfig.borderRadius + 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.30),
              blurRadius: 18,
              spreadRadius: -2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: _submitting
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : Text(
                'Next',
                style: AppTextStyles.buttonText
                    .copyWith(color: AppColors.white, letterSpacing: 0.3),
              ),
      ),
    );
  }

  TextStyle _miniLabelStyle() => GoogleFonts.poppins(
        fontSize: 11,
        color: AppColors.grey500,
        fontWeight: FontWeight.w500,
      );
}
