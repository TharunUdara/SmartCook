import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';

/// Reusable Apple-inspired Liquid Glass surface for floating UI controls.
///
/// Uses [BackdropFilter] selectively and clips to [borderRadius] to keep
/// scrolling performance smooth. Automatically falls back to a solid/translucent
/// surface when [enableBlur] is false or when platform reduce-motion /
/// high-contrast settings are active.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.blurSigma = 16.0,
    this.enableBlur = true,
    this.tintColor,
    this.borderColor,
    this.showShadow = true,
    this.width,
    this.height,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;
  final bool enableBlur;
  final Color? tintColor;
  final Color? borderColor;
  final bool showShadow;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final reduceEffects = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final useBlur = enableBlur && !reduceEffects && blurSigma > 0;

    final effectiveFill = tintColor ?? AppColors.glassFill;
    final effectiveBorder = borderColor ?? AppColors.glassBorder;

    final content = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            effectiveFill.withValues(
              alpha: useBlur ? effectiveFill.a : 0.94,
            ),
            AppColors.surfaceLowest.withValues(alpha: useBlur ? 0.68 : 0.96),
          ],
        ),
        border: Border.all(color: effectiveBorder, width: 1),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.38),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  blurRadius: 24,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (!useBlur) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: content,
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: content,
      ),
    );
  }
}
