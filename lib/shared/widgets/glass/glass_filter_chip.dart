import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';

/// Pill-shaped filter chip with warm orange active state and smooth transition.
class GlassFilterChip extends StatelessWidget {
  const GlassFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.filledOrangeWhenSelected = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filledOrangeWhenSelected;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (filledOrangeWhenSelected
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.16))
        : AppColors.surfaceElevated.withValues(alpha: 0.85);
    final borderColor = selected
        ? AppColors.primary
        : AppColors.glassBorder.withValues(alpha: 0.16);
    final fgColor = selected
        ? (filledOrangeWhenSelected ? AppColors.background : AppColors.primary)
        : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: selected && filledOrangeWhenSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fgColor),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
