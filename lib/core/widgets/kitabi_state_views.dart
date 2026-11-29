import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import 'kitabi_animated_button.dart';
import 'kitabi_card.dart';

/// Standardized warm-parchment error state card with an optional localized
/// retry CTA when network/API calls fail or the server is unreachable.
class KitabiErrorView extends StatelessWidget {
  const KitabiErrorView({
    super.key,
    required this.message,
    this.title,
    this.retryLabel,
    this.onRetry,
    this.icon = PhosphorIconsRegular.warningCircle,
    this.padding = const EdgeInsets.all(22),
  });

  final String message;
  final String? title;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return KitabiCard(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: palette.errorSoft,
              shape: BoxShape.circle,
              border: Border.all(
                color: palette.error.withValues(alpha: 0.35),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 28, color: palette.error),
          )
              .animate()
              .scale(
                begin: const Offset(0.84, 0.84),
                end: const Offset(1, 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
              )
              .fadeIn(duration: const Duration(milliseconds: 240)),
          if (title != null && title!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: palette.espressoBrown,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedSepia,
              height: 1.45,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 18),
            KitabiAnimatedButton(
              key: const ValueKey('kitabi-error-retry-btn'),
              label: retryLabel ?? l10n.commonRetry,
              leadingIcon: PhosphorIconsRegular.arrowsClockwise,
              enableShimmer: false,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}

/// Standardized warm-parchment empty state card shared across Catalog,
/// Favorites, Orders, Notifications, and Reports.
class KitabiEmptyView extends StatelessWidget {
  const KitabiEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.actionKey,
    this.useCard = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Key? actionKey;
  final bool useCard;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            color: palette.honeyGoldSoft,
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.honeyGold.withValues(alpha: 0.45),
              width: 1.3,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 32, color: palette.espressoBrown),
        )
            .animate()
            .scale(
              begin: const Offset(0.86, 0.86),
              end: const Offset(1, 1),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
            )
            .fadeIn(duration: const Duration(milliseconds: 260)),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: palette.deepInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: palette.mutedSepia,
            height: 1.45,
          ),
        ),
        if (onAction != null && actionLabel != null) ...[
          const SizedBox(height: 18),
          KitabiAnimatedButton(
            key: actionKey,
            label: actionLabel!,
            variant: KitabiButtonVariant.secondary,
            enableShimmer: false,
            leadingIcon: actionIcon,
            onPressed: onAction,
          ),
        ],
      ],
    );

    if (!useCard) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: content,
      );
    }

    return KitabiCard(
      padding: const EdgeInsets.all(24),
      child: content,
    );
  }
}
