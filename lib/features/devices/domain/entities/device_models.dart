enum DeviceTransport { cloud, bluetooth, hotspot, wifi, none }

enum DeviceConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  unavailable,
}

enum DeviceTimerStatus { idle, running, paused, completed }

class DeviceCapabilities {
  const DeviceCapabilities({
    required this.supportsBle,
    required this.supportsHotspot,
    required this.supportsCloud,
    required this.supportsAlarmUpload,
    required this.supportsOta,
  });

  final bool supportsBle;
  final bool supportsHotspot;
  final bool supportsCloud;
  final bool supportsAlarmUpload;
  final bool supportsOta;
}

class HourglassDevice {
  const HourglassDevice({
    required this.id,
    required this.serialNumber,
    required this.ownerId,
    required this.name,
    required this.roomName,
    required this.model,
    required this.hardwareRevision,
    required this.firmwareVersion,
    required this.capabilities,
    required this.lastSeenAt,
    required this.preferredTransport,
    required this.isClaimed,
    required this.isArchived,
  });

  final String id;
  final String serialNumber;
  final String ownerId;
  final String name;
  final String? roomName;
  final String model;

  /// PCB hardware revision, e.g. "r1.0". Used for firmware compatibility checks.
  final String hardwareRevision;
  final String firmwareVersion;
  final DeviceCapabilities capabilities;
  final DateTime? lastSeenAt;
  final DeviceTransport preferredTransport;
  final bool isClaimed;
  final bool isArchived;
}

class DeviceConnectionState {
  const DeviceConnectionState({
    required this.deviceId,
    required this.status,
    required this.activeTransport,
    required this.isAutomatic,
    required this.updatedAt,
    this.lastError,
  });

  final String deviceId;
  final DeviceConnectionStatus status;
  final DeviceTransport activeTransport;
  final bool isAutomatic;
  final DateTime updatedAt;
  final String? lastError;

  bool get isConnected => status == DeviceConnectionStatus.connected;
}

class DeviceTimerState {
  const DeviceTimerState({
    required this.status,
    required this.configuredDuration,
    required this.remaining,
    this.expectedCompletionAt,
  });

  final DeviceTimerStatus status;
  final Duration configuredDuration;
  final Duration remaining;
  final DateTime? expectedCompletionAt;

  DeviceTimerState copyWith({
    DeviceTimerStatus? status,
    Duration? configuredDuration,
    Duration? remaining,
    DateTime? expectedCompletionAt,
  }) {
    return DeviceTimerState(
      status: status ?? this.status,
      configuredDuration: configuredDuration ?? this.configuredDuration,
      remaining: remaining ?? this.remaining,
      expectedCompletionAt: expectedCompletionAt ?? this.expectedCompletionAt,
    );
  }
}

class DeviceTelemetry {
  const DeviceTelemetry({
    required this.deviceId,
    required this.temperatureCelsius,
    required this.humidityPercent,
    required this.orientation,
    required this.signalStrength,
    required this.timer,
    required this.measuredAt,
    required this.isCached,
  });

  final String deviceId;
  final double temperatureCelsius;
  final double humidityPercent;
  final String orientation;
  final int signalStrength;
  final DeviceTimerState timer;
  final DateTime measuredAt;
  final bool isCached;
}
