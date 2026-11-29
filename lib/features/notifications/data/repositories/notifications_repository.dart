import '../../../auth/data/models/user_model.dart';
import '../models/notification_model.dart';

/// Notifications & return-deadline reminder repository shared between mock
/// and Laravel Sanctum implementations.
abstract interface class NotificationsRepository {
  Future<List<NotificationModel>> getNotifications({
    required UserRole role,
    int? userId,
  });

  Future<NotificationModel> markAsRead(int id);

  Future<void> markAllAsRead({required UserRole role});

  Future<List<NotificationModel>> checkDeadlineReminders({
    required UserRole role,
    int? userId,
  });
}
