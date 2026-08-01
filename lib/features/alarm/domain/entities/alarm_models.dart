/// Domain models for alarm tunes.
library;

// ── Upload status ─────────────────────────────────────────────────────────────

enum AlarmUploadStatus {
  selecting,
  validating,
  trimming,
  processing,
  uploading,
  waitingForDevice,
  deviceDownloading,
  savingToFlash,
  verifying,
  completed,
  failed,
  cancelled,
}

// ── Alarm tune ────────────────────────────────────────────────────────────────

class AlarmTune {
  const AlarmTune({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.originalFileName,
    required this.durationSeconds,
    required this.fileSizeBytes,
    required this.isActive,
    required this.createdAt,
    this.processedStoragePath,
    this.sourceStoragePath,
    this.checksum,
  });

  final String id;
  final String ownerId;
  final String name;
  final String originalFileName;
  final int durationSeconds;
  final int fileSizeBytes;

  /// Whether this tune is currently active on at least one device.
  final bool isActive;
  final DateTime createdAt;

  /// Firebase Storage or object-storage path for the processed MP3.
  final String? processedStoragePath;

  /// Firebase Storage or object-storage path for the original source file.
  final String? sourceStoragePath;

  /// SHA-256 hex of the processed file for device-side verification.
  final String? checksum;

  /// Human-readable file size (e.g. "142 KB").
  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    final kb = fileSizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

// ── Per-device upload task ────────────────────────────────────────────────────

class AlarmUploadTask {
  const AlarmUploadTask({
    required this.taskId,
    required this.alarmTuneId,
    required this.deviceId,
    required this.deviceName,
    required this.status,
    required this.startedAt,
    this.progressPercent,
    this.errorMessage,
    this.completedAt,
  });

  final String taskId;
  final String alarmTuneId;
  final String deviceId;
  final String deviceName;
  final AlarmUploadStatus status;
  final DateTime startedAt;
  final int? progressPercent;
  final String? errorMessage;
  final DateTime? completedAt;

  bool get isTerminal =>
      status == AlarmUploadStatus.completed ||
      status == AlarmUploadStatus.failed ||
      status == AlarmUploadStatus.cancelled;

  bool get isInProgress => !isTerminal;
}
