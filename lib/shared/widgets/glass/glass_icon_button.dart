import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import 'liquid_glass_surface.dart';

/// Circular Liquid Glass icon button for hero overlays and floating actions.
class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.iconColor = AppColors.textPrimary,
    this.size = 44,
    this.iconSize = 20,
    this.isActive = false,
    this.enableBlur = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color iconColor;
  final double size;
  final double iconSize;
  final bool isActive;
  final bool enableBlur;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTapDown: widget.onPressed != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: LiquidGlassSurface(
          width: widget.size,
          height: widget.size,
          enableBlur: widget.enableBlur,
          blurSigma: 14,
          borderRadius: BorderRadius.circular(widget.size / 2),
          tintColor: widget.isActive
              ? AppColors.primary.withValues(alpha: 0.24)
              : AppColors.background.withValues(alpha: 0.56),
          borderColor: widget.isActive
              ? AppColors.primary.withValues(alpha: 0.65)
              : AppColors.glassBorder,
          showShadow: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onPressed,
              child: Center(
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: widget.isActive ? AppColors.primary : widget.iconColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Semantics(
        button: true,
        label: widget.tooltip,
        child: Tooltip(
          message: widget.tooltip!,
          child: button,
        ),
      );
    }
    return button;
  }
}
