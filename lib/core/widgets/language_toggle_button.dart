import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../localization/app_localizations.dart';
import '../localization/locale_cubit.dart';
import '../theme/app_colors.dart';

/// Compact animated pill button to switch between Arabic (`AR`) and
/// English (`EN`) from anywhere in the app.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocBuilder<LocaleCubit, LocaleState>(
      builder: (context, state) {
        final isArabic = state.isArabic;

        return Tooltip(
          message: l10n.switchLanguageTooltip,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.read<LocaleCubit>().toggleLocale(),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: palette.softBeige,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.parchmentBorder,
                    width: 1.1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 8,
                        end: 4,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.translate,
                        size: 16,
                        color: palette.espressoBrown,
                      ),
                    ),
                    _LocalePillSegment(
                      label: l10n.languageEn,
                      isActive: !isArabic,
                      palette: palette,
                      textStyle: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(width: 2),
                    _LocalePillSegment(
                      label: l10n.languageAr,
                      isActive: isArabic,
                      palette: palette,
                      textStyle: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LocalePillSegment extends StatelessWidget {
  const _LocalePillSegment({
    required this.label,
    required this.isActive,
    required this.palette,
    required this.textStyle,
  });

  final String label;
  final bool isActive;
  final KitabiPalette palette;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isActive ? palette.espressoBrown : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: (textStyle ?? const TextStyle()).copyWith(
          color: isActive ? palette.warmIvory : palette.mutedSepia,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
        ),
        child: Text(label),
      ),
    );
  }
}
