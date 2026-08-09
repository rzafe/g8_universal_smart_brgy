import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/secure_storage.dart';
import '../../../../core/widgets/app_background.dart';

/// Phone-number login (matches assets/): the resident enters their PH
/// mobile number behind a fixed +63 code, then continues to the PIN screen.
///
/// The account username IS the 11-digit mobile number (`09XXXXXXXXX`) the
/// resident registered with, so the entered +63 number is normalized back to
/// that form before being carried to the MPIN screen.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _mobileController = TextEditingController();
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    // Rebuild so the clear (×) button shows/hides with the field's contents.
    _mobileController.addListener(_onChanged);
    // Prefill + tick "Remember me" if a number was remembered on this device.
    _loadRememberedNumber();
  }

  void _onChanged() => setState(() {});

  /// Convert a stored login number (`09XXXXXXXXX` / `+63XXXXXXXXXX`) to the
  /// 10-digit national form the field holds (`9XXXXXXXXX`).
  String _toNationalDigits(String value) {
    var d = value.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('63')) d = d.substring(2);
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  Future<void> _loadRememberedNumber() async {
    final saved = await SecureStorage.getRememberedUsername();
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() {
        _rememberMe = true;
        _mobileController.text = _toNationalDigits(saved);
      });
    }
  }

  /// Toggle "Remember me". Checking it auto-fills the saved mobile number (if
  /// any); unchecking it forgets the saved number so it won't auto-fill again.
  Future<void> _onRememberChanged(bool value) async {
    setState(() => _rememberMe = value);
    if (value) {
      final saved = await SecureStorage.getRememberedUsername();
      if (saved != null && saved.isNotEmpty && mounted) {
        setState(() => _mobileController.text = _toNationalDigits(saved));
      }
    } else {
      await SecureStorage.setRememberedUsername(null);
    }
  }

  @override
  void dispose() {
    _mobileController
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  /// Bare digits the user typed, with any +63 / leading-0 prefix stripped so
  /// what's left is the 10-digit national number (9XXXXXXXXX).
  String get _localDigits {
    var d = _mobileController.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('63')) d = d.substring(2);
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  /// The login identifier: the 11-digit mobile number (`09XXXXXXXXX`).
  String get _mobileNumber => '0$_localDigits';

  String? _validateMobile(String? _) {
    final d = _localDigits;
    if (d.isEmpty) return 'Mobile number is required';
    if (!RegExp(r'^9\d{9}$').hasMatch(d)) {
      return 'Enter a valid mobile number';
    }
    return null;
  }

  Future<void> _onNext() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Validation passed — dismiss the keyboard before navigating.
    FocusScope.of(context).unfocus();
    // Persist (or clear) the remembered number per the checkbox.
    await SecureStorage.setRememberedUsername(
        _rememberMe ? _mobileNumber : null);
    if (!mounted) return;
    context.go(RoutePaths.mpin, extra: {'mobileNumber': _mobileNumber});
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Login is a root screen — swallow the phone/system back button so it
      // can't pop out of the app or back into a stale route.
      canPop: false,
      child: Scaffold(
        body: AppBackground(
          variant: BackgroundVariant.topCorner,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    SizedBox(height: 80.h),
                    Image.asset(AppAssets.appLogo, width: 90.w),
                    SizedBox(height: 190.h),
                    Text(
                      'Log In',
                      style: AppTextStyles.h2.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Enter your registered phone number',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.primary),
                    ),
                    SizedBox(height: 32.h),
                    _phoneRow(),
                    SizedBox(height: 16.h),
                    _rememberForgotRow(),
                    SizedBox(height: 28.h),
                    _nextButton(),
                    SizedBox(height: 20.h),
                    _signupRow(),
                    SizedBox(height: 24.h),
                    GestureDetector(
                      onTap: () => context.go(RoutePaths.dashboard),
                      child: Text(
                        'Continue as guest?',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    if (AppConfig.appVersion.isNotEmpty)
                      Text(
                        'v${AppConfig.appVersion}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.grey400,
                        ),
                      ),
                    SizedBox(height: 16.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────── Phone number row (Code + Mobile) ───────────────
  Widget _phoneRow() {
    // Top-aligned (not stretched): the Code box keeps its natural height while
    // the Mobile box grows for its error text — see assets/.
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
      decoration: _boxDecoration(),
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
              // Borderless: grey fill + rounding only, no outline.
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
                            // Dismiss the keyboard as soon as a complete, valid
                            // mobile number has been entered.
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
                            // Kill every border state — the global
                            // inputDecorationTheme paints a focused outline
                            // otherwise (the blue oval in ss4.png).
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
                  style: GoogleFonts.poppins(
                      color: AppColors.error, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _rememberForgotRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            SizedBox(
              width: 24.w,
              height: 24.w,
              child: Checkbox(
                value: _rememberMe,
                onChanged: (v) => _onRememberChanged(v ?? false),
                activeColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4)),
              ),
            ),
            SizedBox(width: 8.w),
            Text('Remember me', style: AppTextStyles.bodyMedium),
          ],
        ),
        GestureDetector(
          onTap: () => context
              .push(RoutePaths.otpChannel, extra: {'flow': 'forgotPin'}),
          child: Text.rich(
            TextSpan(
              text: 'Forgot your ',
              style: AppTextStyles.bodyMedium,
              children: [
                TextSpan(
                  text: 'PIN',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const TextSpan(text: '?'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _nextButton() {
    return GestureDetector(
      onTap: _onNext,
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
        child: Text(
          'Next',
          style: AppTextStyles.buttonText
              .copyWith(color: AppColors.white, letterSpacing: 0.3),
        ),
      ),
    );
  }

  Widget _signupRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Don't have an account?", style: AppTextStyles.bodyMedium),
        GestureDetector(
          onTap: () =>
              context.push(RoutePaths.otpChannel, extra: {'flow': 'signup'}),
          child: Text(
            'Sign up here',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  BoxDecoration _boxDecoration({bool error = false}) {
    return BoxDecoration(
      color: AppColors.grey50,
      borderRadius: BorderRadius.circular(AppConfig.borderRadius),
      border: Border.all(
        color: error ? AppColors.error : AppColors.grey200,
        width: error ? 1.5 : 1.0,
      ),
    );
  }

  TextStyle _miniLabelStyle() => GoogleFonts.poppins(
        fontSize: 11,
        color: AppColors.grey500,
        fontWeight: FontWeight.w500,
      );
}
