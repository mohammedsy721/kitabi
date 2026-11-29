import 'package:equatable/equatable.dart';

import '../../data/models/notification_model.dart';

/// Filter segments for the Notifications screen.
enum NotificationsFilter {
  all,
  unread,
}

/// States emitted by [NotificationsCubit].
sealed class NotificationsState extends Equatable {
  const NotificationsState();

  List<NotificationModel> get notifications => const <NotificationModel>[];

  NotificationsFilter get filter => NotificationsFilter.all;

  NotificationModel? get bannerNotification => null;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  @override
  List<Object?> get props => [];
}

final class NotificationsInitial extends NotificationsState {
  const NotificationsInitial();
}

final class NotificationsLoading extends NotificationsState {
  const NotificationsLoading({
    this.notifications = const <NotificationModel>[],
    this.filter = NotificationsFilter.all,
  });

  @override
  final List<NotificationModel> notifications;

  @override
  final NotificationsFilter filter;

  @override
  List<Object?> get props => [notifications, filter];
}

final class NotificationsLoaded extends NotificationsState {
  const NotificationsLoaded({
    required this.notifications,
    this.filter = NotificationsFilter.all,
    this.bannerNotification,
    this.actionError,
    this.actionSuccess,
    this.isRefreshing = false,
  });

  @override
  final List<NotificationModel> notifications;

  @override
  final NotificationsFilter filter;

  @override
  final NotificationModel? bannerNotification;

  final String? actionError;
  final String? actionSuccess;
  final bool isRefreshing;

  List<NotificationModel> get filteredNotifications => switch (filter) {
    NotificationsFilter.all => notifications,
    NotificationsFilter.unread =>
      notifications.where((n) => !n.isRead).toList(growable: false),
  };

  NotificationsLoaded copyWith({
    List<NotificationModel>? notifications,
    NotificationsFilter? filter,
    NotificationModel? bannerNotification,
    bool clearBanner = false,
    String? actionError,
    bool clearActionError = false,
    String? actionSuccess,
    bool clearActionSuccess = false,
    bool? isRefreshing,
  }) {
    return NotificationsLoaded(
      notifications: notifications ?? this.notifications,
      filter: filter ?? this.filter,
      bannerNotification: clearBanner
          ? null
          : (bannerNotification ?? this.bannerNotification),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccess: clearActionSuccess
          ? null
          : (actionSuccess ?? this.actionSuccess),
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
    notifications,
    filter,
    bannerNotification,
    actionError,
    actionSuccess,
    isRefreshing,
  ];
}

final class NotificationsError extends NotificationsState {
  const NotificationsError(
    this.message, {
    this.notifications = const <NotificationModel>[],
    this.filter = NotificationsFilter.all,
  });

  final String message;

  @override
  final List<NotificationModel> notifications;

  @override
  final NotificationsFilter filter;

  @override
  List<Object?> get props => [message, notifications, filter];
}
