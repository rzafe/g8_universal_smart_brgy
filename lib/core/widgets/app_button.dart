import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme/app_colors.dart';
import '../../config/app_config.dart';

/// Premium primary action button used throughout the app.
///
/// Features:
/// - Brand-gradient fill (orange CTA) with a soft top-edge highlight.
/// - Layered shadows so it floats above the surface.
/// - Press-state scale + opacity micro-interaction for tactile feel.
/// - Custom [backgroundColor] overrides the gradient when provided.
class AppButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final IconData? icon;
  final double? width;
  final Color? backgroundColor;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.icon,
    this.width,
    this.backgroundColor,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    if (widget.isOutlined) return _buildOutlined();
    return _buildFilled();
  }

  // ─────────────── Outlined ───────────────
  Widget _buildOutlined() {
    final radius = BorderRadius.circular(AppConfig.borderRadius + 2);
    final child = Container(
      width: widget.width ?? double.infinity,
      height: AppConfig.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.primary, width: 1.6),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.04),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Center(child: _buildChild(color: AppColors.primary)),
    );
    return _wrapTap(child, radius);
  }

  // ─────────────── Filled ───────────────
  Widget _buildFilled() {
    final radius = BorderRadius.circular(AppConfig.borderRadius + 2);
    final useGradient = _enabled && widget.backgroundColor == null;
    final fillColor = !_enabled ? AppColors.grey300 : (widget.backgroundColor);

    final shadow = _enabled
        ? <BoxShadow>[
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.28),
              blurRadius: 20,
              spreadRadius: -2,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.22),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ]
        : null;

    final btn = AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: widget.width ?? double.infinity,
          height: AppConfig.buttonHeight,
          decoration: BoxDecoration(
            gradient: useGradient ? AppColors.ctaGradient : null,
            color: fillColor,
            borderRadius: radius,
            boxShadow: shadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                if (_enabled)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: [
                              Colors.white.withValues(alpha: 0.18),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Center(child: _buildChild()),
              ],
            ),
          ),
        ),
      ),
    );

    return _wrapTap(btn, radius);
  }

  Widget _wrapTap(Widget child, BorderRadius radius) {
    return GestureDetector(
      onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
      onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _enabled ? widget.onPressed : null,
          borderRadius: radius,
          splashColor: Colors.white.withValues(alpha: 0.18),
          highlightColor: Colors.white.withValues(alpha: 0.06),
          child: child,
        ),
      ),
    );
  }

  Widget _buildChild({Color? color}) {
    final fg = color ?? AppColors.white;
    if (widget.isLoading) {
      return SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    }

    final textStyle = GoogleFonts.poppins(
      color: fg,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    );

    if (widget.icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(widget.icon, color: fg, size: 19),
          const SizedBox(width: 9),
          Text(widget.text, style: textStyle),
        ],
      );
    }
    return Text(widget.text, style: textStyle);
  }
}
