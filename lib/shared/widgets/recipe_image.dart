import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_colors.dart';

/// Displays recipe photography from bundled assets with a consistent dark placeholder fallback.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.imageAsset,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.fit = BoxFit.cover,
  });

  final String imageAsset;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.asset(
        imageAsset,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: width,
            height: height,
            color: AppColors.surfaceVariant,
            alignment: Alignment.center,
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: AppColors.secondary,
              size: 36,
            ),
          );
        },
      ),
    );
  }
}
