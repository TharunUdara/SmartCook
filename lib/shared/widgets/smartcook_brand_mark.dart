import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';

/// Displays the official SmartCook logo asset consistently across headers,
/// splash, and authentication screens.
class SmartCookLogoMark extends StatelessWidget {
  const SmartCookLogoMark({
    super.key,
    this.size = 36,
    this.showBadge = true,
    this.badgeRadius = 12,
  });

  final double size;
  final bool showBadge;
  final double badgeRadius;

  static const String assetPath = 'assets/images/smartcook_logo.png';

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      assetPath,
      width: showBadge ? size * 0.72 : size,
      height: showBadge ? size * 0.72 : size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: '${AppConstants.appName} logo',
    );

    if (!showBadge) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: image),
      );
    }

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(badgeRadius),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.32),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(child: image),
    );
  }
}

/// Consistent, modern typography wordmark for SmartCook.
class SmartCookWordmark extends StatelessWidget {
  const SmartCookWordmark({
    super.key,
    this.fontSize = 20,
    this.letterSpacing = -0.45,
  });

  final double fontSize;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppConstants.appName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: letterSpacing,
        height: 1.15,
        color: AppColors.textPrimary,
      ),
    );
  }
}
