/// Domain models for firmware management.
library;

// ── Firmware update status ────────────────────────────────────────────────────

enum FirmwareUpdateStatus {
  idle,
  checking,
  downloading,
  verifying,
  installing,
  restarting,
  reconnecting,
  completed,
  failed,
  rollbackRequired,
}

// ── Firmware release ──────────────────────────────────────────────────────────

class FirmwareRelease {
  const FirmwareRelease({
    required this.id,
    required this.version,
    required this.model,
    required this.hardwareRevision,
    required this.fileSizeBytes,
    required this.storagePath,
    required this.checksum,
    required this.releaseNotes,
    required this.publishedAt,
    required this.isStable,
    required this.minHardwareRevision,
    required this.maxHardwareRevision,
  });

  final String id;
  final String version;

  /// Device model this release targets (e.g. "SHG-1").
  final String model;
  final String hardwareRevision;
  final int fileSizeBytes;

  /// Object-storage path (Firebase Storage or VPS) for the binary.
  final String storagePath;

  /// SHA-256 hex checksum — verified by the ESP32 before flashing.
  final String checksum;
  final String releaseNotes;
  final DateTime publishedAt;

  /// False if this is a beta/canary release.
  final bool isStable;

  /// Hardware revision range this release supports.
  final String minHardwareRevision;
  final String maxHardwareRevision;

  String get formattedSize {
    final kb = fileSizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }
}

// ── Firmware update task ──────────────────────────────────────────────────────

class FirmwareUpdateTask {
  const FirmwareUpdateTask({
    required this.taskId,
    required this.deviceId,
    required this.deviceName,
    required this.fromVersion,
    required this.toVersion,
    required this.releaseId,
    required this.status,
    required this.startedAt,
    this.progressPercent,
    this.errorMessage,
    this.completedAt,
  });

  final String taskId;
  final String deviceId;
  final String deviceName;
  final String fromVersion;
  final String toVersion;
  final String releaseId;
  final FirmwareUpdateStatus status;
  final DateTime startedAt;
  final int? progressPercent;
  final String? errorMessage;
  final DateTime? completedAt;

  bool get isTerminal =>
      status == FirmwareUpdateStatus.completed ||
      status == FirmwareUpdateStatus.failed ||
      status == FirmwareUpdateStatus.rollbackRequired;
}
