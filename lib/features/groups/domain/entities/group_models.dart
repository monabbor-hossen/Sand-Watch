/// Domain models for device groups.
library;

// ── Group command status ────────────────────────────────────────────────────

enum GroupCommandStatus { pending, successful, failed, offline, timedOut }

// ── Per-device result inside a group command ────────────────────────────────

class GroupDeviceResult {
  const GroupDeviceResult({
    required this.deviceId,
    required this.deviceName,
    required this.status,
    this.errorMessage,
  });

  final String deviceId;
  final String deviceName;
  final GroupCommandStatus status;
  final String? errorMessage;
}

// ── Group command result ────────────────────────────────────────────────────

/// Result of sending a command to a group of devices.
///
/// Never reports a single global success when individual devices may have
/// failed. Inspect [deviceResults] to display per-device outcomes.
class GroupCommandResult {
  const GroupCommandResult({
    required this.groupId,
    required this.commandType,
    required this.deviceResults,
    required this.startedAt,
    required this.completedAt,
  });

  final String groupId;
  final String commandType;
  final List<GroupDeviceResult> deviceResults;
  final DateTime startedAt;
  final DateTime completedAt;

  int get totalCount => deviceResults.length;
  int get successCount => deviceResults
      .where((r) => r.status == GroupCommandStatus.successful)
      .length;
  int get failedCount =>
      deviceResults.where((r) => r.status == GroupCommandStatus.failed).length;
  int get offlineCount =>
      deviceResults.where((r) => r.status == GroupCommandStatus.offline).length;
  int get timedOutCount => deviceResults
      .where((r) => r.status == GroupCommandStatus.timedOut)
      .length;

  bool get isFullSuccess => successCount == totalCount;
  bool get hasAnyFailure => failedCount > 0 || timedOutCount > 0;
}

// ── Device group ─────────────────────────────────────────────────────────────

class DeviceGroup {
  const DeviceGroup({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.deviceIds,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.iconName,
  });

  final String id;
  final String ownerId;
  final String name;
  final List<String> deviceIds;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? description;
  final String? iconName;

  int get deviceCount => deviceIds.length;
}
