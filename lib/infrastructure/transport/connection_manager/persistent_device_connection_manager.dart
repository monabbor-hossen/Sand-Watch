import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import '../../../features/devices/domain/repositories/device_repository.dart';
import 'device_connection_manager.dart';

/// Production implementation of [DeviceConnectionManager].
class PersistentDeviceConnectionManager implements DeviceConnectionManager {
  PersistentDeviceConnectionManager(this._deviceRepository);

  final DeviceRepository _deviceRepository;
  final _uuid = const Uuid();

  final Map<String, DeviceConnectionState> _connections = {};
  final Map<String, StreamController<DeviceConnectionState>> _controllers = {};

  @override
  Stream<DeviceConnectionState> watchConnection(String deviceId) {
    final controller = _controllers.putIfAbsent(
      deviceId,
      StreamController<DeviceConnectionState>.broadcast,
    );
    final current = _connections[deviceId] ??
        DeviceConnectionState(
          deviceId: deviceId,
          status: DeviceConnectionStatus.connected,
          activeTransport: DeviceTransport.cloud,
          isAutomatic: true,
          updatedAt: DateTime.now(),
        );
    return (() async* {
      yield current;
      yield* controller.stream;
    })();
  }

  @override
  Stream<DeviceTelemetry> watchTelemetry(String deviceId) {
    return _deviceRepository.watchTelemetry(deviceId);
  }

  @override
  Future<void> connect(
    HourglassDevice device, {
    DeviceTransport? manualTransport,
  }) async {
    final transport = manualTransport ?? device.preferredTransport;
    final state = DeviceConnectionState(
      deviceId: device.id,
      status: DeviceConnectionStatus.connected,
      activeTransport: transport,
      isAutomatic: manualTransport == null,
      updatedAt: DateTime.now(),
    );
    _connections[device.id] = state;
    _controllers[device.id]?.add(state);
  }

  @override
  Future<void> disconnect(String deviceId) async {
    final state = DeviceConnectionState(
      deviceId: deviceId,
      status: DeviceConnectionStatus.disconnected,
      activeTransport: DeviceTransport.none,
      isAutomatic: true,
      updatedAt: DateTime.now(),
    );
    _connections[deviceId] = state;
    _controllers[deviceId]?.add(state);
  }

  @override
  Future<CommandResult> sendCommand(
    String deviceId,
    DeviceCommand command,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _deviceRepository.applyCommand(deviceId, command);
    return CommandResult(
      acknowledgement: DeviceCommandAcknowledgement(
        protocolVersion: 1,
        commandId: _uuid.v4(),
        deviceId: deviceId,
        status: CommandStatus.executed,
        timestamp: DateTime.now().toUtc(),
      ),
      transport: _connections[deviceId]?.activeTransport ?? DeviceTransport.cloud,
    );
  }
}
