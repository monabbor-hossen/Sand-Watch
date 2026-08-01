import '../../../devices/domain/entities/device_models.dart';

// ── Command status ────────────────────────────────────────────────────────────

/// All possible lifecycle states for a device command.
///
/// Never report success only because data was written to Firebase.
/// Prefer [executed] or [accepted] confirmed by the physical device.
enum CommandStatus {
  queued,
  sending,
  accepted,
  executed,
  failed,
  timedOut,
  cancelled,
}

// ── Command base ──────────────────────────────────────────────────────────────

/// Sealed base for all device commands.
///
/// Each command carries a [type] string (used in the JSON envelope) and a
/// [payload] map. All transports (BLE, hotspot, cloud, MQTT) wrap these in
/// a [DeviceCommandEnvelope] before transmission.
sealed class DeviceCommand {
  const DeviceCommand();

  String get type;

  Map<String, Object?> get payload;
}

// ── Timer commands ────────────────────────────────────────────────────────────

final class SetTimerCommand extends DeviceCommand {
  const SetTimerCommand({required this.duration, this.autoStart = false});

  final Duration duration;
  final bool autoStart;

  @override
  String get type => 'set_timer';

  @override
  Map<String, Object?> get payload => {
    'durationSeconds': duration.inSeconds,
    'autoStart': autoStart,
  };
}

final class StartTimerCommand extends DeviceCommand {
  const StartTimerCommand();

  @override
  String get type => 'start';

  @override
  Map<String, Object?> get payload => const {};
}

final class PauseTimerCommand extends DeviceCommand {
  const PauseTimerCommand();

  @override
  String get type => 'pause';

  @override
  Map<String, Object?> get payload => const {};
}

final class ResumeTimerCommand extends DeviceCommand {
  const ResumeTimerCommand();

  @override
  String get type => 'resume';

  @override
  Map<String, Object?> get payload => const {};
}

final class ResetTimerCommand extends DeviceCommand {
  const ResetTimerCommand();

  @override
  String get type => 'reset';

  @override
  Map<String, Object?> get payload => const {};
}

final class AddTimeCommand extends DeviceCommand {
  const AddTimeCommand({required this.additionalDuration});

  final Duration additionalDuration;

  @override
  String get type => 'add_time';

  @override
  Map<String, Object?> get payload => {
    'additionalSeconds': additionalDuration.inSeconds,
  };
}

// ── LED / visual commands ─────────────────────────────────────────────────────

final class SetBrightnessCommand extends DeviceCommand {
  /// [brightness] must be 0–255.
  const SetBrightnessCommand({required this.brightness})
    : assert(brightness >= 0 && brightness <= 255);

  final int brightness;

  @override
  String get type => 'set_brightness';

  @override
  Map<String, Object?> get payload => {'brightness': brightness};
}

final class SetSandColorCommand extends DeviceCommand {
  /// [colorHex] must be a 6-digit hex string, e.g. "F2B84B".
  const SetSandColorCommand({required this.colorHex});

  final String colorHex;

  @override
  String get type => 'set_sand_color';

  @override
  Map<String, Object?> get payload => {'colorHex': colorHex};
}

final class SetMovingSandColorCommand extends DeviceCommand {
  const SetMovingSandColorCommand({required this.colorHex});

  final String colorHex;

  @override
  String get type => 'set_moving_sand_color';

  @override
  Map<String, Object?> get payload => {'colorHex': colorHex};
}

final class SetAnimationSpeedCommand extends DeviceCommand {
  /// [speed] is normalized 0.0 (slowest) to 1.0 (fastest).
  const SetAnimationSpeedCommand({required this.speed})
    : assert(speed >= 0.0 && speed <= 1.0);

  final double speed;

  @override
  String get type => 'set_animation_speed';

  @override
  Map<String, Object?> get payload => {'speed': speed};
}

// ── Audio commands ────────────────────────────────────────────────────────────

final class SetVolumeCommand extends DeviceCommand {
  /// [volume] must be 0–100.
  const SetVolumeCommand({required this.volume})
    : assert(volume >= 0 && volume <= 100);

  final int volume;

  @override
  String get type => 'set_volume';

  @override
  Map<String, Object?> get payload => {'volume': volume};
}

final class PreviewAlarmCommand extends DeviceCommand {
  const PreviewAlarmCommand();

  @override
  String get type => 'preview_alarm';

  @override
  Map<String, Object?> get payload => const {};
}

final class StopAlarmCommand extends DeviceCommand {
  const StopAlarmCommand();

  @override
  String get type => 'stop_alarm';

  @override
  Map<String, Object?> get payload => const {};
}

// ── Scene commands ────────────────────────────────────────────────────────────

final class ApplySceneCommand extends DeviceCommand {
  const ApplySceneCommand({required this.sceneId});

  final String sceneId;

  @override
  String get type => 'apply_scene';

  @override
  Map<String, Object?> get payload => {'sceneId': sceneId};
}

// ── Device management commands ────────────────────────────────────────────────

final class RestartCommand extends DeviceCommand {
  const RestartCommand();

  @override
  String get type => 'restart';

  @override
  Map<String, Object?> get payload => const {};
}

final class RequestDiagnosticsCommand extends DeviceCommand {
  const RequestDiagnosticsCommand();

  @override
  String get type => 'request_diagnostics';

  @override
  Map<String, Object?> get payload => const {};
}

final class TestLedsCommand extends DeviceCommand {
  const TestLedsCommand();

  @override
  String get type => 'test_leds';

  @override
  Map<String, Object?> get payload => const {};
}

final class TestSpeakerCommand extends DeviceCommand {
  const TestSpeakerCommand();

  @override
  String get type => 'test_speaker';

  @override
  Map<String, Object?> get payload => const {};
}

final class TestSensorsCommand extends DeviceCommand {
  const TestSensorsCommand();

  @override
  String get type => 'test_sensors';

  @override
  Map<String, Object?> get payload => const {};
}

final class StartFirmwareUpdateCommand extends DeviceCommand {
  const StartFirmwareUpdateCommand({
    required this.releaseId,
    required this.firmwareUrl,
  });

  final String releaseId;
  final String firmwareUrl;

  @override
  String get type => 'start_firmware_update';

  @override
  Map<String, Object?> get payload => {
    'releaseId': releaseId,
    'firmwareUrl': firmwareUrl,
  };
}

final class FactoryResetRequestCommand extends DeviceCommand {
  const FactoryResetRequestCommand({required this.confirmationToken});

  /// A one-time token generated server-side to prevent accidental resets.
  final String confirmationToken;

  @override
  String get type => 'factory_reset';

  @override
  Map<String, Object?> get payload => {'confirmationToken': confirmationToken};
}

// ── Command envelope ─────────────────────────────────────────────────────────

/// Transport-neutral wrapper sent over every connection type.
///
/// JSON shape:
/// ```json
/// {
///   "protocolVersion": 1,
///   "commandId": "uuid",
///   "deviceId": "HG-A1B2C3D4E5F6",
///   "type": "set_timer",
///   "timestamp": "2026-08-01T12:00:00.000Z",
///   "payload": { ... }
/// }
/// ```
class DeviceCommandEnvelope {
  const DeviceCommandEnvelope({
    required this.protocolVersion,
    required this.commandId,
    required this.deviceId,
    required this.command,
    required this.timestamp,
  });

  final int protocolVersion;
  final String commandId;
  final String deviceId;
  final DeviceCommand command;
  final DateTime timestamp;
}

// ── Acknowledgement ───────────────────────────────────────────────────────────

class DeviceCommandAcknowledgement {
  const DeviceCommandAcknowledgement({
    required this.protocolVersion,
    required this.commandId,
    required this.deviceId,
    required this.status,
    required this.timestamp,
    this.errorCode,
  });

  final int protocolVersion;
  final String commandId;
  final String deviceId;
  final CommandStatus status;
  final DateTime timestamp;
  final String? errorCode;
}

// ── Command result ────────────────────────────────────────────────────────────

class CommandResult {
  const CommandResult({required this.acknowledgement, required this.transport});

  final DeviceCommandAcknowledgement acknowledgement;
  final DeviceTransport transport;

  bool get succeeded =>
      acknowledgement.status == CommandStatus.accepted ||
      acknowledgement.status == CommandStatus.executed;
}
