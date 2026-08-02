import 'dart:convert';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';

/// A placeholder protocol definition for the Hourglass device.
/// 
/// Translates internal `DeviceCommand`s to byte arrays for BLE/WiFi transmission,
/// and decodes incoming byte arrays into `DeviceTelemetry`.
/// 
/// **NOTE**: This must be updated to match the actual firmware protocol.
class DeviceProtocol {
  /// The primary BLE Service UUID for the Hourglass.
  static const String serviceUuid = '0000180F-0000-1000-8000-00805F9B34FB'; // Example
  
  /// The characteristic UUID to write commands to.
  static const String commandCharacteristicUuid = '00002A19-0000-1000-8000-00805F9B34FB'; // Example
  
  /// The characteristic UUID to subscribe to for telemetry notifications.
  static const String telemetryCharacteristicUuid = '00002A19-0000-1000-8000-00805F9B34FB'; // Example

  /// Encodes a command into a byte array payload expected by the device.
  static List<int> encodeCommand(DeviceCommand command) {
    // For this prototype, we'll encode it as JSON.
    // In production, this might be a tightly packed binary struct.
    final Map<String, dynamic> payload = {
      'type': command.runtimeType.toString(),
    };

    if (command is SetTimerCommand) {
      payload['duration_sec'] = command.duration.inSeconds;
      payload['auto_start'] = command.autoStart;
    } else if (command is AddTimeCommand) {
      payload['add_sec'] = command.additionalDuration.inSeconds;
    }

    return utf8.encode(jsonEncode(payload));
  }

  /// Decodes a raw byte payload from the device into telemetry data.
  static DeviceTelemetry? decodeTelemetry(String deviceId, List<int> data) {
    try {
      final json = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
      return DeviceTelemetry(
        deviceId: deviceId,
        temperatureCelsius: (json['temp'] as num?)?.toDouble() ?? 22.0,
        humidityPercent: (json['hum'] as num?)?.toDouble() ?? 50.0,
        orientation: (json['orientation'] as String?) ?? 'Upright',
        signalStrength: (json['rssi'] as int?) ?? -50,
        timer: DeviceTimerState(
          status: _parseStatus(json['status'] as String?),
          configuredDuration: Duration(seconds: (json['cfg_sec'] as int?) ?? 600),
          remaining: Duration(seconds: (json['rem_sec'] as int?) ?? 600),
        ),
        measuredAt: DateTime.now(),
        isCached: false,
      );
    } catch (_) {
      return null;
    }
  }

  static DeviceTimerStatus _parseStatus(String? status) {
    switch (status) {
      case 'running': return DeviceTimerStatus.running;
      case 'paused': return DeviceTimerStatus.paused;
      case 'completed': return DeviceTimerStatus.completed;
      default: return DeviceTimerStatus.idle;
    }
  }
}
