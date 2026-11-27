import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_colors.dart';

class TimeBadge extends StatelessWidget {
  const TimeBadge({super.key, required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) {
    return _MetaPill(
      icon: Icons.schedule_rounded,
      label: '$minutes min',
      color: AppColors.secondary,
    );
  }
}

class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({super.key, required this.difficulty});

  final String difficulty;

  Color get _accentColor {
    switch (difficulty.toLowerCase()) {
      case 'hard':
        return AppColors.error;
      case 'medium':
        return AppColors.primary;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _MetaPill(
      icon: Icons.local_fire_department_rounded,
      label: difficulty,
      color: _accentColor,
    );
  }
}

class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.isSampleData});

  final bool isSampleData;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSampleData
              ? AppColors.border
              : AppColors.primary.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSampleData ? Icons.menu_book_rounded : Icons.auto_awesome_rounded,
            size: 12,
            color: isSampleData ? AppColors.textSecondary : AppColors.primary,
          ),
          const SizedBox(width: 4),
          Text(
            isSampleData ? 'Sample' : 'AI Crafted',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isSampleData ? AppColors.textSecondary : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
