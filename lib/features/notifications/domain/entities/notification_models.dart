/// Domain models for app notifications.
library;

// ── Notification type ─────────────────────────────────────────────────────────

enum NotificationType {
  timerCompleted,
  deviceOffline,
  deviceOnline,
  firmwareAvailable,
  automationFailed,
  securityAlert,
  alarmUploadCompleted,
  alarmUploadFailed,
  generic,
}

// ── App notification ──────────────────────────────────────────────────────────

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.receivedAt,
    required this.isRead,
    this.deviceId,
    this.deviceName,
    this.actionRoute,
    this.actionPayload,
  });

  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime receivedAt;
  final bool isRead;

  /// If this notification is tied to a specific device.
  final String? deviceId;
  final String? deviceName;

  /// GoRouter route to navigate to when the notification is tapped.
  final String? actionRoute;

  /// Additional payload (e.g. JSON) passed to the action route.
  final Map<String, String>? actionPayload;
}
