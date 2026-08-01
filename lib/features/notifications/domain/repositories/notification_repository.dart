import '../../../../core/result/result.dart';
import '../entities/notification_models.dart';

/// Contract for in-app notification management.
///
/// Implementations: [FakeNotificationRepository] (demo), [FirebaseNotificationRepository] (Phase 8).
abstract interface class NotificationRepository {
  /// Stream of all notifications for [userId], newest first.
  Stream<List<AppNotification>> watchNotifications(String userId);

  /// Unread count, emitted on every change.
  Stream<int> watchUnreadCount(String userId);

  Future<Result<void>> markAsRead({required String notificationId});

  Future<Result<void>> markAllAsRead({required String userId});

  Future<Result<void>> deleteNotification({required String notificationId});

  /// Configure which notification types the user wants to receive.
  Future<Result<void>> updatePreferences({
    required String userId,
    required Set<NotificationType> enabledTypes,
  });
}
