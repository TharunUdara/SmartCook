import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';

/// Subtle animated skeleton placeholder for recipe cards while loading.
class RecipeCardSkeleton extends StatefulWidget {
  const RecipeCardSkeleton({
    super.key,
    this.height = 110,
    this.borderRadius = 16,
  });

  final double height;
  final double borderRadius;

  @override
  State<RecipeCardSkeleton> createState() => _RecipeCardSkeletonState();
}

class _RecipeCardSkeletonState extends State<RecipeCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final alpha = 0.45 + (_controller.value * 0.35);
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: AppColors.border),
          ),
        );
      },
    );
  }
}
