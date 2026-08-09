import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_config.dart';
import '../../../../config/routes/route_paths.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/widgets/app_background.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class MpinView extends StatefulWidget {
  final String mobileNumber;
  const MpinView({super.key, required this.mobileNumber});

  @override
  State<MpinView> createState() => _MpinViewState();
}

class _MpinViewState extends State<MpinView> {
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  /// Auto-submits once all [AppConfig.mpinLength] digits are entered (the design
  /// has no explicit button — completing the PIN logs you in).
  void _onCompleted(String mpin) {
    // Don't fire a second login while one is already in flight (e.g. the
    // resident edits the boxes during loading, re-completing the PIN).
    if (context.read<AuthBloc>().state is AuthLoading) return;
    context.read<AuthBloc>().add(
          LoginRequested(mobileNumber: widget.mobileNumber, mpin: mpin),
        );
  }

  /// Navigate away, dropping the keyboard first so the tap isn't swallowed by
  /// keyboard dismissal. Ignored while a login request is in flight so the
  /// resident can't leave (or be popped) mid-authentication — this gates the
  /// back chevron, the swap-account button, and the phone/system back button.
  void _navigate(String path) {
    if (context.read<AuthBloc>().state is AuthLoading) return;
    FocusScope.of(context).unfocus();
    context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // This screen is reached via context.go (no back-stack entry), so a raw
      // system back would exit the app. Intercept it and route to login, the
      // same as the on-screen back chevron — works during loading too.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _navigate(RoutePaths.login);
      },
      child: Scaffold(
        body: AppBackground(
          variant: BackgroundVariant.topCorner,
          child: SafeArea(
            child: BlocListener<AuthBloc, AuthState>(
              listener: (context, state) {
                if (state is AuthLoading) {
                  // Drop the keyboard while the request is in flight so the back
                  // button stays reachable and the layout settles. The boxes
                  // remain editable — tapping one brings the keyboard back.
                  FocusScope.of(context).unfocus();
                } else if (state is AuthError) {
                  // Clear the boxes so the resident can re-enter their PIN.
                  _pinController.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message)),
                  );
                } else if (state is AuthAuthenticated) {
                  context.go(RoutePaths.dashboard);
                }
              },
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
                        child: BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final loading = state is AuthLoading;
                            return IconButton(
                              icon: const Icon(Icons.chevron_left),
                              color: AppColors.primary,
                              // Disabled (greyed) while authenticating.
                              onPressed: loading
                                  ? null
                                  : () => _navigate(RoutePaths.login),
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Image.asset(AppAssets.appLogo, width: 90.w),
                    SizedBox(height: 200.h),
                    Text(
                      'Enter PIN',
                      style: AppTextStyles.h2.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Enter your pin code for authentication',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.primary),
                    ),
                    SizedBox(height: 32.h),
                    // Username pill with switch-account icon
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 18.w, vertical: 14.h),
                      decoration: BoxDecoration(
                        color: AppColors.grey50,
                        borderRadius:
                            BorderRadius.circular(AppConfig.borderRadius),
                        border: Border.all(color: AppColors.grey200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.mobileNumber.isEmpty
                                  ? 'Mobile number'
                                  : widget.mobileNumber,
                              style: AppTextStyles.bodyLarge.copyWith(
                                color: widget.mobileNumber.isEmpty
                                    ? AppColors.grey400
                                    : AppColors.black,
                              ),
                            ),
                          ),
                          BlocBuilder<AuthBloc, AuthState>(
                            builder: (context, state) {
                              final loading = state is AuthLoading;
                              return GestureDetector(
                                // Blocked while authenticating.
                                onTap: loading
                                    ? null
                                    : () => _navigate(RoutePaths.login),
                                child: Icon(
                                  Icons.swap_horiz,
                                  color: loading
                                      ? AppColors.grey300
                                      : AppColors.grey500,
                                  size: 22.sp,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 28.h),
                    // 4-box MPIN entry
                    PinCodeTextField(
                      appContext: context,
                      length: AppConfig.mpinLength,
                      controller: _pinController,
                      // MpinView owns _pinController and disposes it; don't let
                      // the field dispose it too (would double-dispose on pop).
                      autoDisposeControllers: false,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      obscuringCharacter: '●',
                      animationType: AnimationType.fade,
                      // No fill: boxes render flat/transparent (matches ss2.png).
                      enableActiveFill: false,
                      backgroundColor: Colors.transparent,
                      // Kill the default drop shadow the package paints per box.
                      boxShadows: const [],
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
                      ),
                      onChanged: (_) {},
                      onCompleted: _onCompleted,
                    ),
                    SizedBox(height: 28.h),
                    // No button — the PIN auto-submits on completion. Show progress
                    // while the login request is in flight.
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        if (state is! AuthLoading) return SizedBox(height: 24.h);
                        return SizedBox(
                          height: 24.h,
                          width: 24.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(AppColors.primary),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 40.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
