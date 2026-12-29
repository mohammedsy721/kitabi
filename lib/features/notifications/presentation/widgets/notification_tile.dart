import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/notification_model.dart';

/// Warm-paper notification tile supporting RTL/LTR unread accent borders,
/// urgency coloring, relative timestamps, and swipe-to-mark-read.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.index,
    required this.onTap,
    required this.onMarkRead,
  });

  final NotificationModel notification;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final (IconData icon, Color accentColor, Color softBg, String? badgeText) =
        _resolveVisuals(l10n, palette);

    final isUnread = !notification.isRead;

    Widget card = StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        onTap: onTap,
        padding: EdgeInsets.zero,
        backgroundColor: isUnread
            ? palette.warmIvory
            : palette.warmIvory.withValues(alpha: 0.78),
        borderColor: isUnread
            ? accentColor.withValues(alpha: 0.45)
            : palette.parchmentBorder,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // RTL/LTR-aware unread accent bar
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: isUnread ? 4.5 : 0,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(16),
                    bottomStart: Radius.circular(16),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: softBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.35),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(icon, size: 20, color: accentColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    notification.localizedTitle(locale),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: palette.deepInk,
                                      fontWeight: isUnread
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (badgeText != null && isUnread) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: softBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      badgeText,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: accentColor,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.localizedBody(locale),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isUnread
                                    ? palette.deepInk
                                    : palette.mutedSepia,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  _formatRelativeTime(
                                    notification.createdAt,
                                    l10n,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.mutedSepia,
                                    fontSize: 11,
                                  ),
                                ),
                                const Spacer(),
                                if (isUnread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (isUnread) {
      card = Dismissible(
        key: ValueKey('notification-dismiss-${notification.id}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) async {
          onMarkRead();
          return false;
        },
        background: Container(
          decoration: BoxDecoration(
            color: palette.successSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: palette.success.withValues(alpha: 0.4),
            ),
          ),
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsetsDirectional.only(end: 20),
          child: Icon(
            PhosphorIconsRegular.envelopeOpen,
            color: palette.success,
            size: 22,
          ),
        ),
        child: card,
      );
    }

    return card;
  }

  (IconData, Color, Color, String?) _resolveVisuals(
    AppLocalizations l10n,
    KitabiPalette palette,
  ) {
    switch (notification.type) {
      case NotificationType.returnReminder:
        if (notification.isOverdue) {
          return (
            PhosphorIconsRegular.clockCountdown,
            palette.error,
            palette.errorSoft,
            l10n.notificationsBadgeOverdue,
          );
        }
        if (notification.isUrgent) {
          return (
            PhosphorIconsRegular.clockCountdown,
            palette.warning,
            palette.warningSoft,
            l10n.notificationsBadgeDueSoon,
          );
        }
        return (
          PhosphorIconsRegular.calendar,
          palette.warning,
          palette.warningSoft,
          null,
        );
      case NotificationType.newOrder:
        return (
          PhosphorIconsRegular.receipt,
          palette.espressoBrown,
          palette.honeyGoldSoft,
          l10n.notificationsBadgeNew,
        );
      case NotificationType.orderStatusChanged:
        return (
          PhosphorIconsRegular.arrowsClockwise,
          palette.info,
          palette.infoSoft,
          null,
        );
      case NotificationType.walletTopupRequest:
        return (
          PhosphorIconsRegular.wallet,
          palette.espressoBrown,
          palette.honeyGoldSoft,
          l10n.notificationsBadgeWallet,
        );
      case NotificationType.walletTopupApproved:
        return (
          PhosphorIconsRegular.wallet,
          palette.success,
          palette.successSoft,
          l10n.walletStatusApproved,
        );
      case NotificationType.walletTopupRejected:
        return (
          PhosphorIconsRegular.wallet,
          palette.error,
          palette.errorSoft,
          l10n.walletStatusRejected,
        );
    }
  }

  String _formatRelativeTime(DateTime createdAt, AppLocalizations l10n) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 2) {
      return l10n.notificationsJustNow;
    }
    if (diff.inHours < 1) {
      return l10n.notificationsMinutesAgo(diff.inMinutes);
    }
    if (diff.inDays < 1) {
      return l10n.notificationsHoursAgo(diff.inHours);
    }
    return l10n.notificationsDaysAgo(diff.inDays);
  }
}
