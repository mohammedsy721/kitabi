import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Central theme configuration for Kitabi's Warm Paper & Classic Library identity.
abstract final class KitabiTheme {
  static const double cardRadius = 16;
  static const double controlRadius = 14;

  /// Builds the locale-aware Material 3 [ThemeData] for Kitabi.
  static ThemeData light(Locale locale) {
    const palette = KitabiPalette.light;
    final textTheme = KitabiTypography.textThemeForLocale(
      locale,
      palette: palette,
    );

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: palette.espressoBrown,
      onPrimary: palette.warmIvory,
      primaryContainer: palette.softBeige,
      onPrimaryContainer: palette.espressoDark,
      secondary: palette.honeyGold,
      onSecondary: palette.deepInk,
      secondaryContainer: palette.honeyGoldSoft,
      onSecondaryContainer: palette.espressoDark,
      tertiary: palette.info,
      onTertiary: palette.warmIvory,
      tertiaryContainer: palette.infoSoft,
      onTertiaryContainer: palette.deepInk,
      error: palette.error,
      onError: palette.warmIvory,
      errorContainer: palette.errorSoft,
      onErrorContainer: palette.error,
      surface: palette.warmIvory,
      onSurface: palette.deepInk,
      surfaceContainerHighest: palette.softBeige,
      onSurfaceVariant: palette.mutedSepia,
      outline: palette.parchmentBorder,
      outlineVariant: palette.softBeige,
      shadow: palette.warmShadow,
      scrim: palette.deepInk.withValues(alpha: 0.45),
      inverseSurface: palette.espressoBrown,
      onInverseSurface: palette.parchmentCream,
      inversePrimary: palette.honeyGoldLight,
    );

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      side: BorderSide(color: palette.parchmentBorder, width: 1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.parchmentCream,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[
        palette,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.parchmentCream,
        foregroundColor: palette.deepInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: palette.espressoBrown, size: 22),
      ),
      cardTheme: CardThemeData(
        color: palette.warmIvory,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: palette.parchmentBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.warmIvory,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: palette.mutedSepia),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: palette.espressoBrown,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: palette.mutedSepia.withValues(alpha: 0.72),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(
          color: palette.error,
          fontWeight: FontWeight.w600,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: palette.parchmentBorder, width: 1.1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: palette.espressoBrown, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: palette.error, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: palette.error, width: 1.7),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(
            color: palette.parchmentBorder.withValues(alpha: 0.6),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.espressoBrown,
          foregroundColor: palette.warmIvory,
          disabledBackgroundColor: palette.softBeige,
          disabledForegroundColor: palette.mutedSepia,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: palette.warmIvory,
          foregroundColor: palette.espressoBrown,
          side: BorderSide(color: palette.parchmentBorder, width: 1.2),
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.espressoBrown,
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.softBeige,
        selectedColor: palette.espressoBrown,
        labelStyle: textTheme.labelMedium!,
        side: BorderSide(color: palette.parchmentBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.espressoBrown,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.warmIvory,
        ),
        shape: controlShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.warmIvory,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.warmIvory,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
      ),
    );
  }
}
