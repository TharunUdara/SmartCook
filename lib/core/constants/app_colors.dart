import 'package:material_ui/material_ui.dart';

/// SmartCook dark-mode color palette aligned with Stitch DESIGN.md
/// ("Elevated Culinary Tech" + Apple-inspired Liquid Glass tokens).
abstract final class AppColors {
  // Base & Surface layers (from DESIGN.md)
  static const Color background = Color(0xFF131313);
  static const Color surfaceLowest = Color(0xFF0E0E0E);
  static const Color surface = Color(0xFF1C1B1B);
  static const Color surfaceElevated = Color(0xFF201F1F);
  static const Color surfaceVariant = Color(0xFF2A2A2A);
  static const Color surfaceHighest = Color(0xFF353534);
  static const Color surfaceBright = Color(0xFF393939);

  // Borders & Outlines
  static const Color border = Color(0xFF333333);
  static const Color outline = Color(0xFFA48C7F);
  static const Color outlineVariant = Color(0xFF564338);

  // Culinary Brand Accents
  static const Color primary = Color(0xFFFF8C42);
  static const Color primaryContainer = Color(0xFFFF8C42);
  static const Color secondary = Color(0xFFFFB68D);
  static const Color secondaryWarm = Color(0xFFFFB871);
  static const Color success = Color(0xFF4CAF50);
  static const Color successBright = Color(0xFF78DC77);
  static const Color error = Color(0xFFEF5350);
  static const Color errorSoft = Color(0xFFFFB4AB);
  static const Color warning = Color(0xFFFFB74D);

  // Typography
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textOnSurface = Color(0xFFE5E2E1);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textWarmMuted = Color(0xFFDDC1B3);
  static const Color textMuted = Color(0xFF7A7A7A);

  // Liquid Glass tokens
  static const Color glassFill = Color(0xB81E1E1E); // ~72% translucent dark
  static const Color glassFillElevated = Color(0xCC252322); // ~80% translucent
  static const Color glassBorder = Color(0x33FFFFFF); // 20% crisp highlight
  static const Color glassInnerHighlight = Color(0x1AFFFFFF); // 10% inner sheen
  static const Color glassWarmTint = Color(0x14FF8C42); // 8% warm orange tint
}
