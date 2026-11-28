import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import 'liquid_glass_surface.dart';

/// Translucent Liquid Glass wrapper for modal bottom sheets.
class GlassBottomSheet extends StatelessWidget {
  const GlassBottomSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: LiquidGlassSurface(
        blurSigma: 20,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        tintColor: AppColors.surfaceElevated.withValues(alpha: 0.88),
        borderColor: AppColors.glassBorder,
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.textMuted.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
