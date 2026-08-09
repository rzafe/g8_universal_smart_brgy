import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';
import '../../config/routes/route_paths.dart';
import '../../core/utils/app_assets.dart';
import '../../core/utils/secure_storage.dart';
import '../../core/widgets/app_background.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(AppConfig.splashDuration);
    // "Remember me" persists the mobile number; if it's set, skip the login
    // screen and go straight to PIN entry with that number prefilled.
    final remembered = await SecureStorage.getRememberedUsername();
    if (!mounted) return;
    if (remembered != null && remembered.isNotEmpty) {
      context.go(RoutePaths.mpin, extra: {'mobileNumber': remembered});
    } else {
      context.go(RoutePaths.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Splash auto-navigates; swallow the phone/system back button so it can't
      // exit the app while the splash delay is running.
      canPop: false,
      child: Scaffold(
        body: AppBackground(
          variant: BackgroundVariant.dualCorner,
          child: Center(
            child: Image.asset(
              AppAssets.appLogo,
              width: 140.w,
            ).animate().fadeIn(duration: 600.ms).scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1, 1),
                ),
          ),
        ),
      ),
    );
  }
}
