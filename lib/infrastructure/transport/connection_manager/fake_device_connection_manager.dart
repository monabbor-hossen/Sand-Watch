import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/data/repositories/fake_device_repository.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import 'device_connection_manager.dart';

class FakeDeviceConnectionManager implements DeviceConnectionManager {
  FakeDeviceConnectionManager(this._deviceRepository);

  final FakeDeviceRepository _deviceRepository;
  final _uuid = const Uuid();
  final Map<String, DeviceConnectionState> _connections = {};
  final Map<String, StreamController<DeviceConnectionState>> _controllers = {};
  final Set<String> _commandsInFlight = {};

  @override
  Stream<DeviceConnectionState> watchConnection(String deviceId) {
    final controller = _controllers.putIfAbsent(
      deviceId,
      StreamController<DeviceConnectionState>.broadcast,
    );
    final current = _connections[deviceId];
    return current == null
        ? controller.stream
        : (() async* {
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
    _emit(
      DeviceConnectionState(
        deviceId: device.id,
        status: DeviceConnectionStatus.connecting,
        activeTransport: transport,
        isAutomatic: manualTransport == null,
        updatedAt: DateTime.now(),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _emit(
      DeviceConnectionState(
        deviceId: device.id,
        status: transport == DeviceTransport.none
            ? DeviceConnectionStatus.unavailable
            : DeviceConnectionStatus.connected,
        activeTransport: transport,
        isAutomatic: manualTransport == null,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> disconnect(String deviceId) async {
    _emit(
      DeviceConnectionState(
        deviceId: deviceId,
        status: DeviceConnectionStatus.disconnected,
        activeTransport: DeviceTransport.none,
        isAutomatic: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<CommandResult> sendCommand(
    String deviceId,
    DeviceCommand command,
  ) async {
    final deduplicationKey = '$deviceId:${command.type}:${command.payload}';
    if (!_commandsInFlight.add(deduplicationKey)) {
      throw StateError('An identical command is already being delivered.');
    }
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final connection = _connections[deviceId];
      final status = connection?.isConnected == true
          ? CommandStatus.executed
          : CommandStatus.failed;
      return CommandResult(
        acknowledgement: DeviceCommandAcknowledgement(
          protocolVersion: 1,
          commandId: _uuid.v4(),
          deviceId: deviceId,
          status: status,
          timestamp: DateTime.now().toUtc(),
          errorCode: status == CommandStatus.failed ? 'offline' : null,
        ),
        transport: connection?.activeTransport ?? DeviceTransport.none,
      );
    } finally {
      _commandsInFlight.remove(deduplicationKey);
    }
  }

  void _emit(DeviceConnectionState state) {
    _connections[state.deviceId] = state;
    _controllers[state.deviceId]?.add(state);
  }
}
