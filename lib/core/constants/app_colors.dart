import 'package:material_ui/material_ui.dart';

/// SmartCook dark-mode color palette inspired by the user's coral-red &
/// warm-cream reference photo, harmonized with Apple-inspired Liquid Glass tokens.
abstract final class AppColors {
  // Base & Surface layers (deep warm charcoal)
  static const Color background = Color(0xFF121010);
  static const Color surfaceLowest = Color(0xFF0D0B0B);
  static const Color surface = Color(0xFF1B1818);
  static const Color surfaceElevated = Color(0xFF231F1E);
  static const Color surfaceVariant = Color(0xFF2C2726);
  static const Color surfaceHighest = Color(0xFF36302E);
  static const Color surfaceBright = Color(0xFF3D3634);

  // Borders & Outlines
  static const Color border = Color(0xFF362F2E);
  static const Color outline = Color(0xFFA88E89);
  static const Color outlineVariant = Color(0xFF59433F);

  // Culinary Brand Accents (coral-red / warm orange inspired by reference photo)
  static const Color primary = Color(0xFFFF5A48);
  static const Color primaryContainer = Color(0xFFFF6D4D);
  static const Color primaryWarm = Color(0xFFFF7A45);
  static const Color secondary = Color(0xFFFFA594);
  static const Color secondaryWarm = Color(0xFFFFB899);
  static const Color success = Color(0xFF4CAF50);
  static const Color successBright = Color(0xFF78DC77);
  static const Color error = Color(0xFFEF5350);
  static const Color errorSoft = Color(0xFFFFB4AB);
  static const Color warning = Color(0xFFFFB74D);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF574C), Color(0xFFFF7A45)],
  );

  // Typography (warm cream-white inspired by reference photo)
  static const Color textPrimary = Color(0xFFFAF5F4);
  static const Color textOnSurface = Color(0xFFEBE4E2);
  static const Color textSecondary = Color(0xFFB8AEAC);
  static const Color textWarmMuted = Color(0xFFDDC5BF);
  static const Color textMuted = Color(0xFF827876);

  // Liquid Glass tokens
  static const Color glassFill = Color(0xBD1D1919); // ~74% translucent dark
  static const Color glassFillElevated = Color(0xCF262120); // ~81% translucent
  static const Color glassBorder = Color(0x36FAF5F4); // 21% warm cream highlight
  static const Color glassInnerHighlight = Color(0x1AFAF5F4); // 10% inner sheen
  static const Color glassWarmTint = Color(0x18FF5A48); // ~9% coral-orange tint
}
