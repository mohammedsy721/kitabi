import 'package:flutter/material.dart';

/// Raw color tokens defining the Warm Paper & Classic Library palette.
///
/// UI widgets should access these tokens via `Theme.of(context)` and
/// `context.kitabiColors` (`KitabiPalette` ThemeExtension) rather than
/// referencing raw colors directly.
abstract final class KitabiColors {
  // Surfaces & Backgrounds
  static const Color parchmentCream = Color(0xFFFAF5EB);
  static const Color warmIvory = Color(0xFFFFFDF9);
  static const Color softBeige = Color(0xFFF1E6D2);

  // Brand & Accents
  static const Color espressoBrown = Color(0xFF4A2E1B);
  static const Color espressoDark = Color(0xFF331F12);
  static const Color espressoLight = Color(0xFF6B462D);
  static const Color honeyGold = Color(0xFFC89B3C);
  static const Color honeyGoldLight = Color(0xFFE5C882);
  static const Color honeyGoldSoft = Color(0xFFF6ECD4);

  // Typography
  static const Color deepInk = Color(0xFF2B1B12);
  static const Color mutedSepia = Color(0xFF7A6352);

  // Borders & Skeletons
  static const Color parchmentBorder = Color(0xFFE5D5BC);
  static const Color shimmerBase = Color(0xFFEDE0C8);
  static const Color shimmerHighlight = Color(0xFFFAF5EB);
  static const Color warmShadow = Color(0x144A2E1B);

  // Semantic Status
  static const Color success = Color(0xFF2E7D5B);
  static const Color successSoft = Color(0xFFE6F2EC);
  static const Color warning = Color(0xFFD9822B);
  static const Color warningSoft = Color(0xFFFAF0E1);
  static const Color error = Color(0xFFB83B3B);
  static const Color errorSoft = Color(0xFFF9E8E8);
  static const Color info = Color(0xFF3B6E8C);
  static const Color infoSoft = Color(0xFFE8F0F5);
}

/// ThemeExtension exposing Kitabi's semantic library palette through [ThemeData].
@immutable
class KitabiPalette extends ThemeExtension<KitabiPalette> {
  const KitabiPalette({
    required this.parchmentCream,
    required this.warmIvory,
    required this.softBeige,
    required this.espressoBrown,
    required this.espressoDark,
    required this.espressoLight,
    required this.honeyGold,
    required this.honeyGoldLight,
    required this.honeyGoldSoft,
    required this.deepInk,
    required this.mutedSepia,
    required this.parchmentBorder,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.warmShadow,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.info,
    required this.infoSoft,
  });

  /// Default warm-paper light palette.
  static const KitabiPalette light = KitabiPalette(
    parchmentCream: KitabiColors.parchmentCream,
    warmIvory: KitabiColors.warmIvory,
    softBeige: KitabiColors.softBeige,
    espressoBrown: KitabiColors.espressoBrown,
    espressoDark: KitabiColors.espressoDark,
    espressoLight: KitabiColors.espressoLight,
    honeyGold: KitabiColors.honeyGold,
    honeyGoldLight: KitabiColors.honeyGoldLight,
    honeyGoldSoft: KitabiColors.honeyGoldSoft,
    deepInk: KitabiColors.deepInk,
    mutedSepia: KitabiColors.mutedSepia,
    parchmentBorder: KitabiColors.parchmentBorder,
    shimmerBase: KitabiColors.shimmerBase,
    shimmerHighlight: KitabiColors.shimmerHighlight,
    warmShadow: KitabiColors.warmShadow,
    success: KitabiColors.success,
    successSoft: KitabiColors.successSoft,
    warning: KitabiColors.warning,
    warningSoft: KitabiColors.warningSoft,
    error: KitabiColors.error,
    errorSoft: KitabiColors.errorSoft,
    info: KitabiColors.info,
    infoSoft: KitabiColors.infoSoft,
  );

  final Color parchmentCream;
  final Color warmIvory;
  final Color softBeige;
  final Color espressoBrown;
  final Color espressoDark;
  final Color espressoLight;
  final Color honeyGold;
  final Color honeyGoldLight;
  final Color honeyGoldSoft;
  final Color deepInk;
  final Color mutedSepia;
  final Color parchmentBorder;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color warmShadow;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color info;
  final Color infoSoft;

  /// Warm gradient used for backgrounds and hero surfaces.
  LinearGradient get warmPaperGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          parchmentCream,
          softBeige.withValues(alpha: 0.72),
          parchmentCream,
        ],
      );

  /// Subtle box shadow matching aged paper depth.
  List<BoxShadow> get cardShadows => [
        BoxShadow(
          color: warmShadow,
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: espressoBrown.withValues(alpha: 0.03),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  @override
  KitabiPalette copyWith({
    Color? parchmentCream,
    Color? warmIvory,
    Color? softBeige,
    Color? espressoBrown,
    Color? espressoDark,
    Color? espressoLight,
    Color? honeyGold,
    Color? honeyGoldLight,
    Color? honeyGoldSoft,
    Color? deepInk,
    Color? mutedSepia,
    Color? parchmentBorder,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? warmShadow,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? info,
    Color? infoSoft,
  }) {
    return KitabiPalette(
      parchmentCream: parchmentCream ?? this.parchmentCream,
      warmIvory: warmIvory ?? this.warmIvory,
      softBeige: softBeige ?? this.softBeige,
      espressoBrown: espressoBrown ?? this.espressoBrown,
      espressoDark: espressoDark ?? this.espressoDark,
      espressoLight: espressoLight ?? this.espressoLight,
      honeyGold: honeyGold ?? this.honeyGold,
      honeyGoldLight: honeyGoldLight ?? this.honeyGoldLight,
      honeyGoldSoft: honeyGoldSoft ?? this.honeyGoldSoft,
      deepInk: deepInk ?? this.deepInk,
      mutedSepia: mutedSepia ?? this.mutedSepia,
      parchmentBorder: parchmentBorder ?? this.parchmentBorder,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      warmShadow: warmShadow ?? this.warmShadow,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
    );
  }

  @override
  KitabiPalette lerp(covariant ThemeExtension<KitabiPalette>? other, double t) {
    if (other is! KitabiPalette) return this;
    return KitabiPalette(
      parchmentCream: Color.lerp(parchmentCream, other.parchmentCream, t)!,
      warmIvory: Color.lerp(warmIvory, other.warmIvory, t)!,
      softBeige: Color.lerp(softBeige, other.softBeige, t)!,
      espressoBrown: Color.lerp(espressoBrown, other.espressoBrown, t)!,
      espressoDark: Color.lerp(espressoDark, other.espressoDark, t)!,
      espressoLight: Color.lerp(espressoLight, other.espressoLight, t)!,
      honeyGold: Color.lerp(honeyGold, other.honeyGold, t)!,
      honeyGoldLight: Color.lerp(honeyGoldLight, other.honeyGoldLight, t)!,
      honeyGoldSoft: Color.lerp(honeyGoldSoft, other.honeyGoldSoft, t)!,
      deepInk: Color.lerp(deepInk, other.deepInk, t)!,
      mutedSepia: Color.lerp(mutedSepia, other.mutedSepia, t)!,
      parchmentBorder: Color.lerp(parchmentBorder, other.parchmentBorder, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight:
          Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      warmShadow: Color.lerp(warmShadow, other.warmShadow, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
    );
  }
}

/// Convenient accessor for [KitabiPalette] through `Theme.of(context)`.
extension KitabiThemeContext on BuildContext {
  KitabiPalette get kitabiColors =>
      Theme.of(this).extension<KitabiPalette>() ?? KitabiPalette.light;
}
