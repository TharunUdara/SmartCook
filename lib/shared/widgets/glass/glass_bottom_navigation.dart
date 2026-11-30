import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import 'liquid_glass_surface.dart';

/// Destination item metadata for [GlassBottomNavigation].
class GlassNavDestination {
  const GlassNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating Liquid Glass capsule navigation bar for SmartCook's primary tabs.
class GlassBottomNavigation extends StatelessWidget {
  const GlassBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<GlassNavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LiquidGlassSurface(
              blurSigma: 22,
              borderRadius: BorderRadius.circular(32),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              tintColor: const Color(0xCC22201F),
              borderColor: const Color(0x3DFFFFFF),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(destinations.length, (index) {
                  final dest = destinations[index];
                  final isSelected = index == selectedIndex;
                  return Expanded(
                    child: _NavItemButton(
                      destination: dest,
                      isSelected: isSelected,
                      onTap: () => onDestinationSelected(index),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemButton extends StatelessWidget {
  const _NavItemButton({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final GlassNavDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pillRadius = BorderRadius.circular(999);
    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: Center(
        heightFactor: 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: pillRadius,
            splashColor: Colors.white.withValues(alpha: 0.12),
            highlightColor: Colors.white.withValues(alpha: 0.06),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minWidth: 74),
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: pillRadius,
                border: isSelected
                    ? Border.all(
                        color: AppColors.primary.withValues(alpha: 0.28),
                        width: 1,
                      )
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? destination.selectedIcon : destination.icon,
                    size: 20,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}