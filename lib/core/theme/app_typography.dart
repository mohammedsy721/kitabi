import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Locale-aware typography builder for Kitabi.
///
/// - Arabic (`ar`): Uses `Cairo` consistently for clean editorial legibility.
/// - English (`en`): Pairs `Playfair Display` for headings & book titles with
///   `Plus Jakarta Sans` for UI copy, metadata, and actions.
abstract final class KitabiTypography {
  /// Builds the full Material [TextTheme] tailored for [locale].
  static TextTheme textThemeForLocale(
    Locale locale, {
    KitabiPalette palette = KitabiPalette.light,
  }) {
    final isArabic = locale.languageCode == 'ar';
    return isArabic
        ? _buildArabicTextTheme(palette)
        : _buildEnglishTextTheme(palette);
  }

  static TextTheme _buildArabicTextTheme(KitabiPalette palette) {
    final base = GoogleFonts.cairoTextTheme();
    return base.copyWith(
      displayLarge: GoogleFonts.cairo(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: palette.deepInk,
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: palette.deepInk,
      ),
      displaySmall: GoogleFonts.cairo(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: palette.deepInk,
      ),
      headlineLarge: GoogleFonts.cairo(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: palette.deepInk,
      ),
      headlineMedium: GoogleFonts.cairo(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: palette.deepInk,
      ),
      headlineSmall: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: palette.deepInk,
      ),
      titleLarge: GoogleFonts.cairo(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: palette.deepInk,
      ),
      titleMedium: GoogleFonts.cairo(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: palette.deepInk,
      ),
      titleSmall: GoogleFonts.cairo(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: palette.mutedSepia,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: palette.deepInk,
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: palette.deepInk,
      ),
      bodySmall: GoogleFonts.cairo(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: palette.mutedSepia,
      ),
      labelLarge: GoogleFonts.cairo(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: palette.deepInk,
      ),
      labelMedium: GoogleFonts.cairo(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: palette.mutedSepia,
      ),
      labelSmall: GoogleFonts.cairo(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: palette.mutedSepia,
      ),
    );
  }

  static TextTheme _buildEnglishTextTheme(KitabiPalette palette) {
    final base = GoogleFonts.plusJakartaSansTextTheme();
    return base.copyWith(
      displayLarge: GoogleFonts.playfairDisplay(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
        color: palette.deepInk,
      ),
      displayMedium: GoogleFonts.playfairDisplay(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.24,
        letterSpacing: -0.25,
        color: palette.deepInk,
      ),
      displaySmall: GoogleFonts.playfairDisplay(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.28,
        color: palette.deepInk,
      ),
      headlineLarge: GoogleFonts.playfairDisplay(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: palette.deepInk,
      ),
      headlineMedium: GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.32,
        color: palette.deepInk,
      ),
      headlineSmall: GoogleFonts.playfairDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: palette.deepInk,
      ),
      titleLarge: GoogleFonts.playfairDisplay(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: palette.deepInk,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: palette.deepInk,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: palette.mutedSepia,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: palette.deepInk,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: palette.deepInk,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: palette.mutedSepia,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
        height: 1.25,
        color: palette.deepInk,
      ),
      labelMedium: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.25,
        color: palette.mutedSepia,
      ),
      labelSmall: GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
        height: 1.25,
        color: palette.mutedSepia,
      ),
    );
  }
}
