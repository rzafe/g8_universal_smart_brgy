import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'route_names.dart';
import 'route_paths.dart';
import '../../features/splash/splash_view.dart';
import '../../features/auth/presentation/views/login_view.dart';
import '../../features/auth/presentation/views/mpin_view.dart';
import '../../features/auth/presentation/views/signup_view.dart';
import '../../features/auth/presentation/views/otp_channel_view.dart';
import '../../features/auth/presentation/views/otp_code_view.dart';
import '../../features/auth/presentation/views/create_pin_view.dart';
import '../../features/auth/presentation/views/change_pin_view.dart';
import '../../features/auth/presentation/views/validate_mobile_view.dart';
import '../../features/auth/data/datasources/locations_remote_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/presentation/cubit/signup_cubit.dart';
import '../../core/network/api_client.dart';
import '../../core/error/exceptions.dart';
import '../theme/app_colors.dart';
import '../../features/dashboard/data/datasources/dashboard_remote_datasource.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/dashboard/presentation/views/dashboard_view.dart';
import '../../features/profile/data/datasources/profile_remote_datasource.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../features/profile/presentation/cubit/profile_update_cubit.dart';
import '../../features/profile/presentation/views/profile_view.dart';
import '../../features/profile/presentation/views/profile_update_request_view.dart';
import '../../features/profile/presentation/views/profile_update_requests_list_view.dart';
import '../../features/about/presentation/views/about_view.dart';
import '../../features/legal/presentation/views/privacy_policy_view.dart';
import '../../features/legal/presentation/views/terms_conditions_view.dart';
import '../../features/delete_account/data/datasources/delete_account_remote_datasource.dart';
import '../../features/delete_account/presentation/cubit/delete_account_cubit.dart';
import '../../features/delete_account/presentation/views/delete_account_view.dart';
import '../../features/kyc/data/datasources/kyc_remote_datasource.dart';
import '../../features/kyc/presentation/cubit/kyc_cubit.dart';
import '../../features/kyc/presentation/views/kyc_view.dart';
import '../../features/clearance/domain/entities/clearance_application.dart';
import '../../features/clearance/data/datasources/clearance_remote_datasource.dart';
import '../../features/clearance/presentation/cubit/clearance_cubit.dart';
import '../../features/clearance/presentation/views/clearance_application_view.dart';
import '../../features/clearance/presentation/views/clearance_success_view.dart';
import '../../features/barangay_id/domain/entities/barangay_id_application.dart';
import '../../features/barangay_id/data/datasources/barangay_id_remote_datasource.dart';
import '../../features/barangay_id/presentation/cubit/barangay_id_cubit.dart';
import '../../features/barangay_id/presentation/views/barangay_id_application_view.dart';
import '../../features/barangay_id/presentation/views/barangay_id_success_view.dart';
import '../../features/certificate_residency/domain/entities/residency_application.dart';
import '../../features/certificate_residency/data/datasources/residency_remote_datasource.dart';
import '../../features/certificate_residency/presentation/cubit/residency_cubit.dart';
import '../../features/certificate_residency/presentation/views/residency_application_view.dart';
import '../../features/certificate_residency/presentation/views/residency_success_view.dart';
import '../../features/certificate_indigency/domain/entities/indigency_application.dart';
import '../../features/certificate_indigency/data/datasources/indigency_remote_datasource.dart';
import '../../features/certificate_indigency/presentation/cubit/indigency_cubit.dart';
import '../../features/certificate_indigency/presentation/views/indigency_application_view.dart';
import '../../features/certificate_indigency/presentation/views/indigency_success_view.dart';
import '../../features/barangay_certification/domain/entities/certification_application.dart';
import '../../features/barangay_certification/data/datasources/certification_remote_datasource.dart';
import '../../features/barangay_certification/presentation/cubit/certification_cubit.dart';
import '../../features/barangay_certification/presentation/views/certification_application_view.dart';
import '../../features/barangay_certification/presentation/views/certification_success_view.dart';
import '../../features/my_requests/data/datasources/my_requests_remote_datasource.dart';
import '../../features/my_requests/presentation/cubit/my_requests_cubit.dart';
import '../../features/my_requests/presentation/views/my_requests_view.dart';
import '../../features/my_requests/domain/entities/request_summary.dart';
import '../../features/my_requests/presentation/views/request_details_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: RoutePaths.splash,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashView(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: RoutePaths.mpin,
        name: RouteNames.mpin,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MpinView(mobileNumber: extra?['mobileNumber'] ?? '');
        },
      ),
      GoRoute(
        path: RoutePaths.signup,
        name: RouteNames.signup,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return BlocProvider(
            create: (_) =>
                SignupCubit(LocationsRemoteDataSource(ApiClient())),
            child: SignupView(
              verifiedChannel: extra?['channel'] as String?,
              verifiedIdentifier: extra?['identifier'] as String?,
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.otpChannel,
        name: RouteNames.otpChannel,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return OtpChannelView(flow: extra?['flow'] as String?);
        },
      ),
      GoRoute(
        path: RoutePaths.otpCode,
        name: RouteNames.otpCode,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final flow = extra?['flow'] as String?;
          final isSignup = flow == 'signup';
          final channelStr = (extra?['channel'] as String?) ?? 'sms';
          final identifier = (extra?['identifier'] as String?) ?? '';
          final isForgot = flow == 'forgotPin';
          // Settings menu, resident already logged in — the OTP was already
          // sent (and its recipient resolved server-side) before this route
          // was pushed, so there's no channel/identifier to carry here.
          final isChangePin = flow == 'changePin';
          final ds = AuthRemoteDataSource(ApiClient());
          return OtpCodeView(
            // Signup and forgot-PIN verify the code against the backend here.
            // Signup then collects the resident's details (verified contact
            // carried in, pre-filled + locked); forgot-PIN carries the
            // verified code into the Create-PIN screen to reset the MPIN.
            // Change-PIN verifies against the caller's own account (JWT).
            onVerify: isChangePin
                ? (code) => _verifyChangePinOtp(ds, code)
                : (isSignup || isForgot)
                    ? (code) => _verifyOtp(ds, channelStr, identifier, code)
                    : null,
            onResend: isChangePin
                ? () => _resendChangePinOtp(context, ds)
                : isSignup
                    ? () => _resendOtp(context, ds, channelStr, identifier, signup: true)
                    : isForgot
                        ? () => _resendOtp(context, ds, channelStr, identifier, signup: false)
                        : null,
            onCompleted: (code) {
              if (isSignup) {
                context.pushNamed(RouteNames.signup, extra: {
                  'channel': channelStr,
                  'identifier': identifier,
                });
              } else if (isForgot) {
                context.pushNamed(RouteNames.createPin, extra: {
                  'channel': channelStr,
                  'identifier': identifier,
                  'otp_code': code,
                });
              } else if (isChangePin) {
                context.pushNamed(RouteNames.changePin, extra: {
                  'otp_code': code,
                });
              } else {
                context.pushNamed(RouteNames.createPin);
              }
            },
          );
        },
      ),
      GoRoute(
        path: RoutePaths.createPin,
        name: RouteNames.createPin,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final channelStr = (extra?['channel'] as String?) ?? 'sms';
          final identifier = (extra?['identifier'] as String?) ?? '';
          final otpCode = (extra?['otp_code'] as String?) ?? '';
          // Forgot-PIN arrives with a verified OTP + contact → reset the MPIN.
          final canReset = identifier.isNotEmpty && otpCode.isNotEmpty;
          final ds = AuthRemoteDataSource(ApiClient());
          return CreatePinView(
            onSubmit: canReset
                ? (pin) => _resetMpin(ds, channelStr, identifier, otpCode, pin)
                : null,
            onCompleted: (_) {
              if (canReset) _resetSnack(context);
              context.goNamed(RouteNames.login);
            },
          );
        },
      ),
      GoRoute(
        path: RoutePaths.validateMobile,
        name: RouteNames.validateMobile,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final channelStr = extra?['channel'] == 'email' ? 'email' : 'sms';
          final channel =
              channelStr == 'email' ? OtpChannel.email : OtpChannel.sms;
          final flow = extra?['flow'] as String?;
          final isSignup = flow == 'signup';
          final isForgot = flow == 'forgotPin';
          final ds = AuthRemoteDataSource(ApiClient());
          return ValidateMobileView(
            channel: channel,
            flow: flow,
            // Signup sends a registration OTP (otp_send_channel); forgot-PIN
            // sends a recovery OTP (otp_send_reset, which requires an existing
            // account). Any other flow keeps UI-only behaviour.
            onSubmit: isSignup
                ? (id) => _sendSignupOtp(ds, channelStr, id)
                : isForgot
                    ? (id) => _sendResetOtp(ds, channelStr, id)
                    : null,
            onNext: (id) => context.pushNamed(RouteNames.otpCode, extra: {
              'flow': flow,
              'channel': channelStr,
              'identifier': id,
            }),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.forgotPin,
        name: RouteNames.forgotPin,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Forgot PIN'),
      ),
      GoRoute(
        path: RoutePaths.changePin,
        name: RouteNames.changePin,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final otpCode = (extra?['otp_code'] as String?) ?? '';
          final ds = AuthRemoteDataSource(ApiClient());
          return ChangePinView(
            onSubmit: (oldPin, newPin) =>
                _changeMpin(ds, otpCode, oldPin, newPin),
            onCompleted: () {
              _changePinSnack(context);
              context.go(RoutePaths.dashboard);
            },
          );
        },
      ),
      GoRoute(
        path: RoutePaths.dashboard,
        name: RouteNames.dashboard,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              DashboardCubit(DashboardRemoteDataSource(ApiClient()))
                ..loadDashboard(),
          child: const DashboardView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.profile,
        name: RouteNames.profile,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ProfileCubit(ProfileRemoteDataSource(ApiClient()))..loadProfile(),
          child: const ProfileView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.profileUpdate,
        name: RouteNames.profileUpdate,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ProfileUpdateCubit(ProfileRemoteDataSource(ApiClient())),
          child: const ProfileUpdateRequestView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.profileUpdateRequests,
        name: RouteNames.profileUpdateRequests,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ProfileUpdateCubit(ProfileRemoteDataSource(ApiClient()))
                ..loadRequests(),
          child: const ProfileUpdateRequestsListView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.deleteAccount,
        name: RouteNames.deleteAccount,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              DeleteAccountCubit(DeleteAccountRemoteDataSource(ApiClient())),
          child: const DeleteAccountView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.about,
        name: RouteNames.about,
        builder: (context, state) => const AboutView(),
      ),
      GoRoute(
        path: RoutePaths.privacyPolicy,
        name: RouteNames.privacyPolicy,
        builder: (context, state) => const PrivacyPolicyView(),
      ),
      GoRoute(
        path: RoutePaths.termsConditions,
        name: RouteNames.termsConditions,
        builder: (context, state) => const TermsConditionsView(),
      ),
      GoRoute(
        path: RoutePaths.kyc,
        name: RouteNames.kyc,
        builder: (context, state) => BlocProvider(
          create: (_) => KycCubit(
            KycRemoteDataSource(ApiClient()),
            LocationsRemoteDataSource(ApiClient()),
          )..loadProfile(),
          child: const KycView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.comingSoon,
        name: RouteNames.comingSoon,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _PlaceholderScreen(title: extra?['title'] ?? 'Coming Soon');
        },
      ),
      GoRoute(
        path: RoutePaths.myRequests,
        name: RouteNames.myRequests,
        builder: (context, state) => BlocProvider(
          create: (_) => MyRequestsCubit(
            MyRequestsRemoteDataSource(ApiClient()),
          )..loadRequests(),
          child: const MyRequestsView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.requestDetails,
        name: RouteNames.requestDetails,
        builder: (context, state) =>
            RequestDetailsView(request: state.extra as RequestSummary),
      ),
      GoRoute(
        path: RoutePaths.clearance,
        name: RouteNames.clearance,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ClearanceCubit(ClearanceRemoteDataSource(ApiClient())),
          child: const ClearanceApplicationView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.clearanceSuccess,
        name: RouteNames.clearanceSuccess,
        builder: (context, state) =>
            ClearanceSuccessView(result: state.extra as ClearanceResult),
      ),
      GoRoute(
        path: RoutePaths.barangayId,
        name: RouteNames.barangayId,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              BarangayIdCubit(BarangayIdRemoteDataSource(ApiClient()))
                ..autofillFromCurrentUser(),
          child: const BarangayIdApplicationView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.barangayIdSuccess,
        name: RouteNames.barangayIdSuccess,
        builder: (context, state) =>
            BarangayIdSuccessView(result: state.extra as BarangayIdResult),
      ),
      GoRoute(
        path: RoutePaths.certificateResidency,
        name: RouteNames.certificateResidency,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              ResidencyCubit(ResidencyRemoteDataSource(ApiClient())),
          child: const ResidencyApplicationView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.certificateResidencySuccess,
        name: RouteNames.certificateResidencySuccess,
        builder: (context, state) =>
            ResidencySuccessView(result: state.extra as ResidencyResult),
      ),
      GoRoute(
        path: RoutePaths.certificateIndigency,
        name: RouteNames.certificateIndigency,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              IndigencyCubit(IndigencyRemoteDataSource(ApiClient())),
          child: const IndigencyApplicationView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.certificateIndigencySuccess,
        name: RouteNames.certificateIndigencySuccess,
        builder: (context, state) =>
            IndigencySuccessView(result: state.extra as IndigencyResult),
      ),
      GoRoute(
        path: RoutePaths.barangayCertification,
        name: RouteNames.barangayCertification,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              CertificationCubit(CertificationRemoteDataSource(ApiClient())),
          child: const CertificationApplicationView(),
        ),
      ),
      GoRoute(
        path: RoutePaths.barangayCertificationSuccess,
        name: RouteNames.barangayCertificationSuccess,
        builder: (context, state) =>
            CertificationSuccessView(result: state.extra as CertificationResult),
      ),
    ],
  );
}

/// Send a first-time sign-up OTP over [channelStr] ('sms'|'email') to
/// [identifier]. Returns `null` on success or a user-facing error message
/// (the backend 409s if the contact already belongs to an account).
Future<String?> _sendSignupOtp(
    AuthRemoteDataSource ds, String channelStr, String identifier) async {
  try {
    final resp = channelStr == 'email'
        ? await ds.sendSignupOtp(channel: 'email', email: identifier)
        : await ds.sendSignupOtp(channel: 'sms', mobileNumber: identifier);
    if (resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'Failed to send OTP';
  } catch (e) {
    return _otpError(e);
  }
}

/// Validate the entered [code]. Returns `null` on success or an error message.
Future<String?> _verifyOtp(AuthRemoteDataSource ds, String channelStr,
    String identifier, String code) async {
  try {
    final resp = channelStr == 'email'
        ? await ds.verifyOtp(channel: 'email', email: identifier, otpCode: code)
        : await ds.verifyOtp(
            channel: 'sms', mobileNumber: identifier, otpCode: code);
    // otp_validation returns HTTP 200 either way; the result lives in `success`.
    if (resp['success'] == true || resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'OTP expired or incorrect';
  } catch (e) {
    return _otpError(e);
  }
}

/// Send a forgot-PIN recovery OTP. Returns `null` on success or an error
/// message (the backend 404s if no account exists for the contact).
Future<String?> _sendResetOtp(
    AuthRemoteDataSource ds, String channelStr, String identifier) async {
  try {
    final resp = channelStr == 'email'
        ? await ds.sendResetOtp(channel: 'email', email: identifier)
        : await ds.sendResetOtp(channel: 'sms', mobileNumber: identifier);
    if (resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'Failed to send OTP';
  } catch (e) {
    return _otpError(e);
  }
}

/// Reset the MPIN after a verified forgot-PIN OTP. Returns `null` on success or
/// an error message.
Future<String?> _resetMpin(AuthRemoteDataSource ds, String channelStr,
    String identifier, String otpCode, String pin) async {
  try {
    final resp = channelStr == 'email'
        ? await ds.resetMpin(
            channel: 'email', email: identifier, otpCode: otpCode, newMpin: pin)
        : await ds.resetMpin(
            channel: 'sms', mobileNumber: identifier, otpCode: otpCode, newMpin: pin);
    if (resp['success'] == true || resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'Could not reset PIN';
  } catch (e) {
    return _otpError(e);
  }
}

/// Resend an OTP ([signup] picks the registration vs. recovery send) and surface
/// the result via a SnackBar.
Future<void> _resendOtp(BuildContext context, AuthRemoteDataSource ds,
    String channelStr, String identifier,
    {required bool signup}) async {
  final error = signup
      ? await _sendSignupOtp(ds, channelStr, identifier)
      : await _sendResetOtp(ds, channelStr, identifier);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(error ?? 'OTP resent'),
        backgroundColor: error == null ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Send a change-PIN OTP to the logged-in resident's own mobile number
/// (endpoint='send_change_pin_otp'; the backend resolves the recipient from
/// the JWT). Returns `null` on success or a user-facing error message.
Future<String?> _sendChangePinOtp(AuthRemoteDataSource ds) async {
  try {
    final resp = await ds.sendChangePinOtp();
    if (resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'Failed to send OTP';
  } catch (e) {
    return _otpError(e);
  }
}

/// Validate a change-PIN [code]. Returns `null` on success or an error message.
Future<String?> _verifyChangePinOtp(AuthRemoteDataSource ds, String code) async {
  try {
    final resp = await ds.verifyChangePinOtp(otpCode: code);
    if (resp['success'] == true || resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'OTP expired or incorrect';
  } catch (e) {
    return _otpError(e);
  }
}

/// Resend the change-PIN OTP and surface the result via a SnackBar.
Future<void> _resendChangePinOtp(
    BuildContext context, AuthRemoteDataSource ds) async {
  final error = await _sendChangePinOtp(ds);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(error ?? 'OTP resent'),
        backgroundColor: error == null ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Change the MPIN after a verified change-PIN OTP. Returns `null` on success
/// or an error message (e.g. the backend rejects an incorrect current PIN).
Future<String?> _changeMpin(AuthRemoteDataSource ds, String otpCode,
    String oldPin, String newPin) async {
  try {
    final resp = await ds.changeMpin(
      otpCode: otpCode,
      oldMpin: oldPin,
      newMpin: newPin,
    );
    if (resp['success'] == true || resp['status'] == true) return null;
    return (resp['message'] as String?) ?? 'Could not change PIN';
  } catch (e) {
    return _otpError(e);
  }
}

/// Confirmation SnackBar after a successful PIN change.
void _changePinSnack(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('PIN changed successfully.'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Confirmation SnackBar after a successful PIN reset.
void _resetSnack(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('PIN reset successfully. Log in with your new PIN.'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

String _otpError(Object e) =>
    e is ServerException ? e.message : 'Something went wrong. Please try again.';

/// Stub for screens outside this scaffold's scope.
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title — coming soon')),
    );
  }
}
