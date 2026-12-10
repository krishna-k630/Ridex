import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Poppins-based typography tokens for RideX.
abstract final class AppTypography {
  static TextTheme textTheme({required bool isDark}) {
    final Color primary = isDark ? AppColors.white : AppColors.primaryText;
    final Color secondary = AppColors.secondaryText;

    TextStyle base(
      double size,
      FontWeight weight,
      Color color, {
      double? height,
    }) {
      // google_fonts falls back locally if CDN returns 500.
      return GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    return TextTheme(
      displayLarge: base(40, FontWeight.w700, primary, height: 1.2),
      displayMedium: base(32, FontWeight.w700, primary, height: 1.2),
      displaySmall: base(28, FontWeight.w700, primary, height: 1.25),
      headlineLarge: base(24, FontWeight.w700, primary, height: 1.3),
      headlineMedium: base(20, FontWeight.w600, primary, height: 1.3),
      headlineSmall: base(18, FontWeight.w600, primary, height: 1.35),
      titleLarge: base(16, FontWeight.w600, primary, height: 1.4),
      titleMedium: base(14, FontWeight.w600, primary, height: 1.4),
      titleSmall: base(12, FontWeight.w600, primary, height: 1.4),
      bodyLarge: base(16, FontWeight.w400, primary, height: 1.5),
      bodyMedium: base(14, FontWeight.w400, secondary, height: 1.5),
      bodySmall: base(12, FontWeight.w400, secondary, height: 1.45),
      labelLarge: base(14, FontWeight.w600, primary, height: 1.3),
      labelMedium: base(12, FontWeight.w500, secondary, height: 1.3),
      labelSmall: base(10, FontWeight.w500, secondary, height: 1.3),
    );
  }
}
