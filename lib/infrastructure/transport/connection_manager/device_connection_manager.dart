import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';

abstract interface class DeviceConnectionManager {
  Stream<DeviceConnectionState> watchConnection(String deviceId);

  Stream<DeviceTelemetry> watchTelemetry(String deviceId);

  Future<void> connect(
    HourglassDevice device, {
    DeviceTransport? manualTransport,
  });

  Future<void> disconnect(String deviceId);

  Future<CommandResult> sendCommand(String deviceId, DeviceCommand command);
}
