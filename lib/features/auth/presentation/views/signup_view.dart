import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/signup_data.dart';
import '../../domain/entities/signup_options.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../cubit/signup_cubit.dart';
import '../cubit/signup_state.dart';
import '../widgets/signup_progress.dart';
import '../widgets/signup_step_header.dart';

/// Resident sign-up flow rebuilt to match the approved design :
/// a 3-step form wizard — Personal Information, Address, Account Information —
/// followed by a dedicated Set-PIN screen and a "Registration Successful"
/// screen. Each form step shows a navy circle icon header, an orange→indigo
/// gradient progress bar ("Step x/3"), and a solid-orange primary button.
///
/// The free-text fields live in this State's controllers; the dropdowns
/// (suffix, sex, and the region→province→municipality→barangay cascade) live in
/// [SignupCubit]. On the final submit they're assembled into [SignupData] and
/// sent to the backend `register` endpoint via [AuthBloc]. There is no
/// auto-login: success routes the resident to Login (see [AuthRegistered]).
class SignupView extends StatefulWidget {
  /// The channel ('sms' or 'email') the resident verified before reaching the
  /// wizard, and the verified value. When set, the matching Account-step field
  /// is pre-filled and locked so the registered contact is the verified one.
  final String? verifiedChannel;
  final String? verifiedIdentifier;

  const SignupView({
    super.key,
    this.verifiedChannel,
    this.verifiedIdentifier,
  });

  @override
  State<SignupView> createState() => _SignupViewState();
}

/// Wizard phases. The first three are the numbered form steps; `pin` and
/// `success` are full-screen states without the progress header.
enum _Phase { personal, address, account, pin, success }

class _SignupViewState extends State<SignupView> {
  static const int _formSteps = 3;

  final _personalKey = GlobalKey<FormState>();
  final _addressKey = GlobalKey<FormState>();
  final _accountKey = GlobalKey<FormState>();

  final _firstNameC = TextEditingController();
  final _middleNameC = TextEditingController();
  final _lastNameC = TextEditingController();
  final _residenceC = TextEditingController();
  final _mobileC = TextEditingController();
  final _emailC = TextEditingController();
  final _mpinC = TextEditingController();
  final _confirmMpinC = TextEditingController();

  _Phase _phase = _Phase.personal;

  // Set when the resident arrived with a pre-verified contact (see widget docs):
  // the corresponding field is pre-filled and locked so they can't register a
  // different, unverified contact than the one the OTP confirmed.
  bool _lockMobile = false;
  bool _lockEmail = false;

  @override
  void initState() {
    super.initState();
    final id = widget.verifiedIdentifier?.trim() ?? '';
    if (id.isNotEmpty) {
      if (widget.verifiedChannel == 'email') {
        _emailC.text = id;
        _lockEmail = true;
      } else {
        _mobileC.text = id;
        _lockMobile = true;
      }
    }
  }

  @override
  void dispose() {
    _firstNameC.dispose();
    _middleNameC.dispose();
    _lastNameC.dispose();
    _residenceC.dispose();
    _mobileC.dispose();
    _emailC.dispose();
    _mpinC.dispose();
    _confirmMpinC.dispose();
    super.dispose();
  }

  int get _stepIndex => switch (_phase) {
        _Phase.personal => 0,
        _Phase.address => 1,
        _Phase.account => 2,
        _ => 2,
      };

  void _onBack() {
    switch (_phase) {
      case _Phase.personal:
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(RoutePaths.login);
        }
      case _Phase.address:
        setState(() => _phase = _Phase.personal);
      case _Phase.account:
        setState(() => _phase = _Phase.address);
      case _Phase.pin:
        setState(() => _phase = _Phase.account);
      case _Phase.success:
        // Account already created; back returns to Login.
        context.go(RoutePaths.login);
    }
  }

  void _onPrimary() {
    switch (_phase) {
      case _Phase.personal:
        if (_personalKey.currentState?.validate() ?? false) {
          setState(() => _phase = _Phase.address);
          // Warm up the address cascade now that we're on the step.
          context.read<SignupCubit>().ensureAddressOptions();
        }
      case _Phase.address:
        if (_addressKey.currentState?.validate() ?? false) {
          setState(() => _phase = _Phase.account);
        }
      case _Phase.account:
        if (_accountKey.currentState?.validate() ?? false) {
          setState(() => _phase = _Phase.pin);
        }
      case _Phase.pin:
        _submit();
      case _Phase.success:
        context.go(RoutePaths.login);
    }
  }

  void _submit() {
    final mpin = _mpinC.text.trim();
    if (mpin.length != AppConfig.mpinLength) {
      _snack('Enter your ${AppConfig.mpinLength}-digit PIN');
      return;
    }
    if (_confirmMpinC.text.trim() != mpin) {
      _snack('PIN does not match');
      return;
    }

    final s = context.read<SignupCubit>().state;
    final data = SignupData(
      firstName: _firstNameC.text.trim(),
      middleName: _middleNameC.text.trim(),
      lastName: _lastNameC.text.trim(),
      suffix: s.suffix,
      sex: s.sex,
      region: s.region,
      province: s.province,
      municipality: s.municipality,
      barangay: s.barangay,
      residenceNumber: _residenceC.text.trim(),
      mobileNumber: _mobileC.text.trim(),
      email: _emailC.text.trim(),
      mpin: mpin,
    );
    context.read<AuthBloc>().add(SignupRequested(data));
  }

  void _snack(String message, {bool success = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthRegistered) {
            setState(() => _phase = _Phase.success);
          } else if (state is AuthError) {
            _snack(state.message);
          }
        },
        child: SafeArea(
          child: _phase == _Phase.success ? _successScreen() : _wizardScreen(),
        ),
      ),
    );
  }

  // ─────────────────────────── Wizard shell ───────────────────────────
  Widget _wizardScreen() {
    final isPin = _phase == _Phase.pin;
    return Column(
      children: [
        _topBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
            child: Column(
              children: [
                SizedBox(height: 8.h),
                SignupStepHeader(
                  icon: _headerIcon(),
                  title: _headerTitle(),
                  subtitle: isPin
                      ? 'Create a 4-digit PIN to secure your account'
                      : null,
                ),
                SizedBox(height: 22.h),
                if (!isPin) ...[
                  SignupProgress(
                    currentStep: _stepIndex,
                    totalSteps: _formSteps,
                  ),
                  SizedBox(height: 28.h),
                ] else
                  SizedBox(height: 8.h),
                _phaseBody(),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              return _primaryButton(
                _primaryLabel(),
                loading: state is AuthLoading,
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _headerIcon() => switch (_phase) {
        _Phase.personal => Icons.person_outline,
        _Phase.address => Icons.home_outlined,
        _Phase.account => Icons.chat_bubble_outline,
        _Phase.pin => Icons.lock_outline,
        _Phase.success => Icons.check_rounded,
      };

  String _headerTitle() => switch (_phase) {
        _Phase.personal => 'Personal Information',
        _Phase.address => 'Address',
        _Phase.account => 'Account Information',
        _Phase.pin => 'Set Your PIN',
        _Phase.success => '',
      };

  String _primaryLabel() => switch (_phase) {
        _Phase.account => 'Set PIN',
        _Phase.pin => 'Create Account',
        _Phase.success => 'Log In',
        _ => 'Next',
      };

  Widget _phaseBody() => switch (_phase) {
        _Phase.personal => _personalStep(),
        _Phase.address => _addressStep(),
        _Phase.account => _accountStep(),
        _Phase.pin => _pinStep(),
        _Phase.success => const SizedBox.shrink(),
      };

  Widget _topBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 24.w, 8.h),
      child: Row(
        children: [
          IconButton(
            onPressed: _onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.black, size: 20),
          ),
          SizedBox(width: 4.w),
          Text(
            'Sign Up',
            style: AppTextStyles.h4.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  // ─────────────── Step 1 · Personal Information ───────────────
  Widget _personalStep() {
    return Form(
      key: _personalKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'First Name',
            hint: 'Enter your first name',
            controller: _firstNameC,
            validator: (v) => Validators.name(v, 'First name'),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Middle Name (Optional)',
            hint: 'Enter your middle name',
            controller: _middleNameC,
            // Optional — many residents have none.
          ),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Last Name',
            hint: 'Enter your last name',
            controller: _lastNameC,
            validator: (v) => Validators.name(v, 'Last name'),
          ),
          SizedBox(height: 16.h),
          BlocBuilder<SignupCubit, SignupState>(
            builder: (context, s) => AppDropdownField(
              label: 'Suffix',
              hint: 'e.g., Jr., Sr., III',
              value: s.suffix,
              options: SignupOptions.suffixes,
              onChanged: context.read<SignupCubit>().setSuffix,
              // Optional.
            ),
          ),
          SizedBox(height: 16.h),
          BlocBuilder<SignupCubit, SignupState>(
            builder: (context, s) => AppDropdownField(
              label: 'Sex',
              hint: 'Select Gender',
              value: s.sex,
              options: SignupOptions.sexes,
              onChanged: context.read<SignupCubit>().setSex,
              validator: (v) => (v == null || v.isEmpty)
                  ? 'Please select your sex'
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────── Step 2 · Address ───────────────
  Widget _addressStep() {
    return Form(
      key: _addressKey,
      child: BlocBuilder<SignupCubit, SignupState>(
        builder: (context, s) {
          final cubit = context.read<SignupCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _addressDropdown(
                label: 'Region',
                hint: 'Select Region',
                value: s.region,
                options: s.regionOptions,
                loading: s.loadingLocations.contains('region'),
                onChanged: cubit.selectRegion,
              ),
              SizedBox(height: 16.h),
              _addressDropdown(
                label: 'Province',
                hint: 'Select Province',
                value: s.province,
                options: s.provinceOptions,
                loading: s.loadingLocations.contains('province'),
                enabled: (s.region?.isNotEmpty ?? false),
                onChanged: cubit.selectProvince,
              ),
              SizedBox(height: 16.h),
              _addressDropdown(
                label: 'Municipality',
                hint: 'Select Municipality',
                value: s.municipality,
                options: s.municipalityOptions,
                loading: s.loadingLocations.contains('municipality'),
                enabled: (s.province?.isNotEmpty ?? false),
                onChanged: cubit.selectMunicipality,
              ),
              SizedBox(height: 16.h),
              _addressDropdown(
                label: 'Barangay',
                hint: 'Select Barangay',
                value: s.barangay,
                options: s.barangayOptions,
                loading: s.loadingLocations.contains('barangay'),
                enabled: (s.municipality?.isNotEmpty ?? false),
                onChanged: cubit.selectBarangay,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                label: 'Residence Number',
                hint: 'House Number, Street Name',
                controller: _residenceC,
                validator: (v) => Validators.required(v, 'Residence number'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Address-cascade dropdown. While a level is loading its hint reads
  /// "Loading…"; once a parent is chosen but no options exist it stays empty
  /// rather than crashing (see [SignupCubit]).
  Widget _addressDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    bool loading = false,
    bool enabled = true,
  }) {
    return AppDropdownField(
      label: label,
      hint: loading ? 'Loading…' : hint,
      value: value,
      options: options,
      enabled: enabled && !loading,
      onChanged: onChanged,
      validator: (v) =>
          (v == null || v.isEmpty) ? 'Please select a $label' : null,
    );
  }

  // ─────────────── Step 3 · Account Information ───────────────
  Widget _accountStep() {
    return Form(
      key: _accountKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'Mobile Number',
            hint: '09XXXXXXXXX',
            controller: _mobileC,
            keyboardType: TextInputType.phone,
            validator: Validators.mobile,
            enabled: !_lockMobile,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
          ),
          if (_lockMobile) _verifiedNote(),
          SizedBox(height: 16.h),
          AppTextField(
            label: 'Email Address',
            hint: 'name@example.com',
            controller: _emailC,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
            enabled: !_lockEmail,
          ),
          if (_lockEmail) _verifiedNote(),
        ],
      ),
    );
  }

  /// Small "verified" caption shown under a locked, OTP-verified field.
  Widget _verifiedNote() {
    return Padding(
      padding: EdgeInsets.only(top: 6.h, left: 4.w),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, size: 14.w, color: AppColors.success),
          SizedBox(width: 4.w),
          Text(
            'Verified',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────── Set PIN ───────────────
  Widget _pinStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pinLabel('Create 4-digit PIN'),
        _pinField(controller: _mpinC),
        SizedBox(height: 10.h),
        _pinLabel('Confirm PIN'),
        _pinField(controller: _confirmMpinC),
      ],
    );
  }

  Widget _pinLabel(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h, left: 2.w),
      child: Text(
        text,
        style: AppTextStyles.labelMedium.copyWith(
          color: AppColors.grey700,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _pinField({required TextEditingController controller}) {
    return PinCodeTextField(
      appContext: context,
      length: AppConfig.mpinLength,
      controller: controller,
      autoDisposeControllers: false,
      keyboardType: TextInputType.number,
      obscureText: true,
      obscuringCharacter: '●',
      animationType: AnimationType.fade,
      enableActiveFill: false,
      backgroundColor: Colors.transparent,
      boxShadows: const [],
      autovalidateMode: AutovalidateMode.disabled,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      pinTheme: PinTheme(
        shape: PinCodeFieldShape.box,
        borderRadius: BorderRadius.circular(12),
        fieldHeight: 56.h,
        fieldWidth: 56.w,
        activeFillColor: Colors.transparent,
        inactiveFillColor: Colors.transparent,
        selectedFillColor: Colors.transparent,
        activeColor: AppColors.primary,
        inactiveColor: AppColors.grey200,
        selectedColor: AppColors.primary,
        errorBorderColor: AppColors.error,
      ),
      onChanged: (_) {},
    );
  }

  // ─────────────────────────── Success screen ───────────────────────────
  Widget _successScreen() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(8.w, 8.h, 24.w, 8.h),
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => context.go(RoutePaths.login),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppColors.black, size: 20),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _successBadge(),
                SizedBox(height: 28.h),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    'Successful',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Registration Successful',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10.h),
                Text(
                  'Your account has been created. Log in with your mobile '
                  'number and PIN to continue.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
          child: _primaryButton('Log In'),
        ),
      ],
    );
  }

  /// Concentric light-navy rings around a filled navy circle with a white
  /// check — the success illustration from the design.
  Widget _successBadge() {
    return Container(
      width: 180.w,
      height: 180.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.06),
      ),
      child: Container(
        width: 132.w,
        height: 132.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
        child: Container(
          width: 88.w,
          height: 88.w,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: Icon(Icons.check_rounded, color: AppColors.white, size: 44.w),
        ),
      ),
    );
  }

  // ─────────────────────────── Shared button ───────────────────────────
  Widget _primaryButton(String label, {bool loading = false}) {
    return GestureDetector(
      onTap: loading ? null : _onPrimary,
      child: Container(
        width: double.infinity,
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(28.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: loading
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : Text(
                label,
                style: AppTextStyles.buttonText.copyWith(letterSpacing: 0.3),
              ),
      ),
    );
  }
}
