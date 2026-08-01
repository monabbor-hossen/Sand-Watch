import '../domain/entities/device_command.dart';

abstract final class DeviceCommandSerializer {
  static Map<String, Object?> toJson(DeviceCommandEnvelope envelope) {
    return {
      'protocolVersion': envelope.protocolVersion,
      'commandId': envelope.commandId,
      'deviceId': envelope.deviceId,
      'type': envelope.command.type,
      'timestamp': envelope.timestamp.toUtc().toIso8601String(),
      'payload': envelope.command.payload,
    };
  }

  static DeviceCommandAcknowledgement acknowledgementFromJson(
    Map<String, Object?> json,
  ) {
    final rawStatus = json['status'] as String;
    final status = switch (rawStatus) {
      'queued' => CommandStatus.queued,
      'sending' => CommandStatus.sending,
      'accepted' => CommandStatus.accepted,
      'executed' => CommandStatus.executed,
      'failed' => CommandStatus.failed,
      'timed_out' => CommandStatus.timedOut,
      'cancelled' => CommandStatus.cancelled,
      _ => throw FormatException('Unknown command status: $rawStatus'),
    };

    return DeviceCommandAcknowledgement(
      protocolVersion: json['protocolVersion'] as int,
      commandId: json['commandId'] as String,
      deviceId: json['deviceId'] as String,
      status: status,
      errorCode: json['errorCode'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
    );
  }
}
