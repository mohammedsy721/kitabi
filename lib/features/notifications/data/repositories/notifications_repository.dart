// واجهة مستودع الإشعارات

import '../../../auth/data/models/user_model.dart';
import '../models/notification_model.dart';

abstract interface class NotificationsRepository {
  Future<List<NotificationModel>> getNotifications({
    required UserRole role,
    int? userId,
  });

  Future<NotificationModel> markAsRead(String id);

  Future<void> markAllAsRead({required UserRole role});

  Future<List<NotificationModel>> checkDeadlineReminders({
    required UserRole role,
    int? userId,
  });
}
