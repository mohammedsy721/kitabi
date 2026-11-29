import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/order_enums.dart';

/// Tactile bilingual segmented toggle switching an order's payment settlement
/// between [PaymentStatus.unpaid] and [PaymentStatus.paid].
class PaymentStatusToggle extends StatelessWidget {
  const PaymentStatusToggle({
    super.key,
    required this.status,
    required this.onChanged,
    this.isLoading = false,
    this.compact = false,
  });

  final PaymentStatus status;
  final ValueChanged<PaymentStatus> onChanged;
  final bool isLoading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      padding: EdgeInsets.all(compact ? 3 : 4),
      decoration: BoxDecoration(
        color: palette.softBeige,
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (final option in PaymentStatus.values)
            _PaymentSegment(
              key: ValueKey('payment-toggle-${option.apiValue}'),
              option: option,
              label: option.localizedLabel(l10n),
              selected: status == option,
              isLoading: isLoading && status != option,
              compact: compact,
              expand: !compact,
              onTap: (isLoading || status == option)
                  ? null
                  : () => onChanged(option),
              color: option.statusColor(palette),
              textStyle: compact
                  ? theme.textTheme.labelSmall
                  : theme.textTheme.labelMedium,
            ),
        ],
      ),
    );
  }
}

class _PaymentSegment extends StatelessWidget {
  const _PaymentSegment({
    super.key,
    required this.option,
    required this.label,
    required this.selected,
    required this.isLoading,
    required this.compact,
    required this.expand,
    required this.onTap,
    required this.color,
    required this.textStyle,
  });

  final PaymentStatus option;
  final String label;
  final bool selected;
  final bool isLoading;
  final bool compact;
  final bool expand;
  final VoidCallback? onTap;
  final Color color;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;

    final pill = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(compact ? 9 : 11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 12,
            vertical: compact ? 5 : 9,
          ),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(compact ? 9 : 11),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.espressoBrown,
                  ),
                )
              else
                Icon(
                  option == PaymentStatus.paid
                      ? PhosphorIconsRegular.checkCircle
                      : PhosphorIconsRegular.money,
                  size: compact ? 13 : 15,
                  color: selected ? palette.warmIvory : palette.mutedSepia,
                ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle?.copyWith(
                    color: selected ? palette.warmIvory : palette.mutedSepia,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return expand ? Expanded(child: pill) : Flexible(child: pill);
  }
}
