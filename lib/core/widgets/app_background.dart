import 'package:flutter/material.dart';

import '../utils/app_assets.dart';

/// Background variants for the auth flow.
/// - [dualCorner] paints `bg1.png` (waves in top-right AND bottom-left) — Landing.
/// - [topCorner]  paints `bg2.png` (waves in top-right only) — Login / MPIN.
enum BackgroundVariant { dualCorner, topCorner }

class AppBackground extends StatelessWidget {
  final Widget child;
  final BackgroundVariant variant;

  const AppBackground({
    super.key,
    required this.child,
    this.variant = BackgroundVariant.topCorner,
  });

  String get _asset => switch (variant) {
        BackgroundVariant.dualCorner => AppAssets.bg1,
        BackgroundVariant.topCorner => AppAssets.bg2,
      };

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: Image.asset(
              _asset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
