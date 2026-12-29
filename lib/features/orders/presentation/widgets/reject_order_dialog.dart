import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/order_model.dart';

/// Opens a confirmation dialog allowing the Library Owner to reject [order]
/// with an optional rejection reason shown to the customer.
///
/// Returns `null` if cancelled; otherwise returns the trimmed reason string
/// (empty string if the owner left the optional reason blank).
Future<String?> showRejectOrderDialog(
  BuildContext context, {
  required OrderModel order,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _RejectOrderDialog(order: order),
  );
}

class _RejectOrderDialog extends StatefulWidget {
  const _RejectOrderDialog({required this.order});

  final OrderModel order;

  @override
  State<_RejectOrderDialog> createState() => _RejectOrderDialogState();
}

class _RejectOrderDialogState extends State<_RejectOrderDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return AlertDialog(
      backgroundColor: palette.warmIvory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.parchmentBorder),
      ),
      title: Row(
        children: [
          Icon(
            PhosphorIconsRegular.xCircle,
            size: 22,
            color: palette.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.ownerOrderRejectDialogTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                color: palette.deepInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.order.orderNumber} • ${widget.order.borrowerName}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: palette.espressoBrown,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.ownerOrderRejectDialogBody,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedSepia,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            KitabiTextField(
              key: const ValueKey('owner-order-reject-reason-field'),
              controller: _reasonController,
              labelText: l10n.ownerOrderRejectReasonLabel,
              hintText: l10n.ownerOrderRejectReasonHint,
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            l10n.commonCancel,
            style: TextStyle(color: palette.mutedSepia),
          ),
        ),
        FilledButton(
          key: const ValueKey('owner-order-reject-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: palette.error,
            foregroundColor: palette.warmIvory,
          ),
          onPressed: () =>
              Navigator.of(context).pop(_reasonController.text.trim()),
          child: Text(l10n.ownerOrderRejectConfirmBtn),
        ),
      ],
    );
  }
}
