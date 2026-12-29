import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/models/notification_model.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';
import '../widgets/in_app_notification_banner.dart';
import '../widgets/notification_tile.dart';

/// Notifications & Return-Deadline Reminders center for both Borrower and
/// Library Owner roles.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthCubit>().currentUser;
      if (user != null) {
        context.read<NotificationsCubit>().loadNotifications(
          role: user.role,
          userId: user.id,
          preserveExisting:
              context.read<NotificationsCubit>().state is NotificationsLoaded,
        );
      }
    });
  }

  void _showSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          content: Row(
            children: [
              Icon(icon, size: 18, color: palette.warmIvory),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.warmIvory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final user = context.watch<AuthCubit>().currentUser;
    final role = user?.role ?? UserRole.borrower;

    return BlocConsumer<NotificationsCubit, NotificationsState>(
      listenWhen: (previous, current) {
        if (current is! NotificationsLoaded) return false;
        final prevError = previous is NotificationsLoaded
            ? previous.actionError
            : null;
        final prevSuccess = previous is NotificationsLoaded
            ? previous.actionSuccess
            : null;
        return (current.actionError != null &&
                current.actionError != prevError) ||
            (current.actionSuccess != null &&
                current.actionSuccess != prevSuccess);
      },
      listener: (context, state) {
        if (state is! NotificationsLoaded) return;
        if (state.actionError != null) {
          _showSnackBar(
            context,
            message: state.actionError!,
            icon: PhosphorIconsRegular.warningCircle,
            backgroundColor: palette.error,
          );
        } else if (state.actionSuccess != null) {
          _showSnackBar(
            context,
            message: state.actionSuccess!,
            icon: PhosphorIconsRegular.checkCircle,
            backgroundColor: palette.success,
          );
        }
        context.read<NotificationsCubit>().clearActionFeedback();
      },
      builder: (context, state) {
        final cubit = context.read<NotificationsCubit>();
        final allNotes = state.notifications;
        final unreadCount = state.unreadCount;
        final activeFilter = state.filter;
        final filteredNotes = switch (activeFilter) {
          NotificationsFilter.all => allNotes,
          NotificationsFilter.unread =>
            allNotes.where((n) => !n.isRead).toList(growable: false),
        };

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
              icon: const BackButtonIcon(),
              tooltip: l10n.commonClose,
            ),
            title: Text(l10n.notificationsTitle),
            actions: [
              IconButton(
                key: const ValueKey('notifications-check-deadlines-btn'),
                tooltip: l10n.notificationsCheckDeadlines,
                onPressed: () =>
                    cubit.checkDeadlines(role: role, userId: user?.id),
                icon: Icon(
                  PhosphorIconsRegular.clockCountdown,
                  color: palette.espressoBrown,
                ),
              ),
              if (unreadCount > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: TextButton.icon(
                    key: const ValueKey('notifications-mark-all-btn'),
                    onPressed: () => cubit.markAllAsRead(role: role),
                    icon: Icon(
                      PhosphorIconsRegular.checks,
                      size: 16,
                      color: palette.espressoBrown,
                    ),
                    label: Text(
                      l10n.notificationsMarkAllRead,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Stack(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(gradient: palette.warmPaperGradient),
                child: RefreshIndicator(
                  color: palette.espressoBrown,
                  backgroundColor: palette.warmIvory,
                  onRefresh: () =>
                      cubit.refreshNotifications(role: role, userId: user?.id),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.notificationsSubtitle,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _NotificationsFilterBar(
                                selected: activeFilter,
                                allCount: allNotes.length,
                                unreadCount: unreadCount,
                                onSelect: cubit.setFilter,
                              ),
                            ],
                          ),
                        ),
                      ),

                      if ((state is NotificationsInitial ||
                              state is NotificationsLoading) &&
                          allNotes.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverList.separated(
                            itemCount: 3,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, _) => KitabiShimmer.box(height: 92),
                          ),
                        )
                      else if (state is NotificationsError && allNotes.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: KitabiErrorView(
                                message: state.message,
                                onRetry: () => cubit.loadNotifications(
                                  role: role,
                                  userId: user?.id,
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (filteredNotes.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: KitabiEmptyView(
                                icon: PhosphorIconsRegular.bellSlash,
                                title:
                                    activeFilter == NotificationsFilter.unread
                                    ? l10n.notificationsEmptyUnreadTitle
                                    : l10n.notificationsEmptyAllTitle,
                                subtitle:
                                    activeFilter == NotificationsFilter.unread
                                    ? l10n.notificationsEmptyUnreadSubtitle
                                    : l10n.notificationsEmptyAllSubtitle,
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                          sliver: SliverList.separated(
                            itemCount: filteredNotes.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = filteredNotes[index];
                              return NotificationTile(
                                key: ValueKey('notification-tile-${item.id}'),
                                notification: item,
                                index: index,
                                onMarkRead: () => cubit.markAsRead(item.id),
                                onTap: () async {
                                  await cubit.markAsRead(item.id);
                                  if (!context.mounted) return;
                                  if (item.type ==
                                      NotificationType.walletTopupRequest) {
                                    context.push(AppRoutes.ownerWalletRequests);
                                  } else if (item.type ==
                                          NotificationType
                                              .walletTopupApproved ||
                                      item.type ==
                                          NotificationType
                                              .walletTopupRejected) {
                                    context.push(AppRoutes.wallet);
                                  } else if (item.relatedOrderId != null) {
                                    context.push(
                                      AppRoutes.orderDetailPath(
                                        item.relatedOrderId!,
                                      ),
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Align(
                alignment: Alignment.topCenter,
                child: InAppNotificationBanner(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationsFilterBar extends StatelessWidget {
  const _NotificationsFilterBar({
    required this.selected,
    required this.allCount,
    required this.unreadCount,
    required this.onSelect,
  });

  final NotificationsFilter selected;
  final int allCount;
  final int unreadCount;
  final ValueChanged<NotificationsFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.softBeige,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        children: [
          _SegBtn(
            key: const ValueKey('notifications-filter-all'),
            label: '${l10n.notificationsFilterAll} ($allCount)',
            selected: selected == NotificationsFilter.all,
            onTap: () => onSelect(NotificationsFilter.all),
          ),
          _SegBtn(
            key: const ValueKey('notifications-filter-unread'),
            label: '${l10n.notificationsFilterUnread} ($unreadCount)',
            selected: selected == NotificationsFilter.unread,
            onTap: () => onSelect(NotificationsFilter.unread),
          ),
        ],
      ),
    );
  }
}

class _SegBtn extends StatelessWidget {
  const _SegBtn({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? palette.espressoBrown : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? palette.warmIvory : palette.mutedSepia,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
