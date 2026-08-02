import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import '../connection_manager/device_connection_manager.dart';
import '../protocol/device_protocol.dart';

class WifiConnectionManager implements DeviceConnectionManager {
  final _uuid = const Uuid();
  
  // Maps device ID to IP address
  final Map<String, String> _deviceIps = {};
  
  final Map<String, StreamController<DeviceConnectionState>> _connectionControllers = {};
  final Map<String, StreamController<DeviceTelemetry>> _telemetryControllers = {};
  final Map<String, Timer> _pollingTimers = {};

  @override
  Stream<DeviceConnectionState> watchConnection(String deviceId) {
    final controller = _connectionControllers.putIfAbsent(
      deviceId,
      () => StreamController<DeviceConnectionState>.broadcast(),
    );
    return controller.stream;
  }

  @override
  Stream<DeviceTelemetry> watchTelemetry(String deviceId) {
    return _telemetryControllers.putIfAbsent(
      deviceId,
      () => StreamController<DeviceTelemetry>.broadcast(),
    ).stream;
  }

  @override
  Future<void> connect(
    HourglassDevice device, {
    DeviceTransport? manualTransport,
  }) async {
    _updateConnectionState(device.id, DeviceConnectionStatus.connecting);

    // In a real scenario, mDNS or a discovery protocol is used to find the IP.
    // We'll simulate finding it on the local network.
    final ip = '192.168.1.100'; // Placeholder IP
    _deviceIps[device.id] = ip;

    try {
      // Test connection
      final res = await http.get(Uri.parse('http://$ip/status')).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        _updateConnectionState(device.id, DeviceConnectionStatus.connected);
        _startPolling(device.id, ip);
      } else {
        _updateConnectionState(device.id, DeviceConnectionStatus.disconnected, 'Invalid response');
      }
    } catch (e) {
      _updateConnectionState(device.id, DeviceConnectionStatus.disconnected, e.toString());
    }
  }

  void _startPolling(String deviceId, String ip) {
    _pollingTimers[deviceId]?.cancel();
    _pollingTimers[deviceId] = Timer.periodic(const Duration(seconds: 2), (timer) async {
      try {
        final res = await http.get(Uri.parse('http://$ip/telemetry')).timeout(const Duration(seconds: 2));
        if (res.statusCode == 200) {
          final bytes = utf8.encode(res.body);
          final telemetry = DeviceProtocol.decodeTelemetry(deviceId, bytes);
          if (telemetry != null) {
            _telemetryControllers[deviceId]?.add(telemetry);
          }
        }
      } catch (_) {
        // Handle disconnect or timeout
      }
    });
  }

  @override
  Future<void> disconnect(String deviceId) async {
    _pollingTimers[deviceId]?.cancel();
    _deviceIps.remove(deviceId);
    _updateConnectionState(deviceId, DeviceConnectionStatus.disconnected);
  }

  @override
  Future<CommandResult> sendCommand(String deviceId, DeviceCommand command) async {
    final ip = _deviceIps[deviceId];
    if (ip == null) {
      return _failedCommand(deviceId);
    }

    try {
      final payload = DeviceProtocol.encodeCommand(command);
      final res = await http.post(
        Uri.parse('http://$ip/command'),
        body: payload,
      ).timeout(const Duration(seconds: 3));

      if (res.statusCode == 200) {
        return CommandResult(
          acknowledgement: DeviceCommandAcknowledgement(
            protocolVersion: 1,
            commandId: _uuid.v4(),
            deviceId: deviceId,
            status: CommandStatus.executed,
            timestamp: DateTime.now().toUtc(),
          ),
          transport: DeviceTransport.wifi,
        );
      }
    } catch (_) {}

    return _failedCommand(deviceId);
  }

  CommandResult _failedCommand(String deviceId) {
    return CommandResult(
      acknowledgement: DeviceCommandAcknowledgement(
        protocolVersion: 1,
        commandId: _uuid.v4(),
        deviceId: deviceId,
        status: CommandStatus.failed,
        timestamp: DateTime.now().toUtc(),
      ),
      transport: DeviceTransport.wifi,
    );
  }
  
  void _updateConnectionState(String deviceId, DeviceConnectionStatus status, [String? error]) {
    final state = DeviceConnectionState(
      deviceId: deviceId,
      status: status,
      activeTransport: status == DeviceConnectionStatus.connected ? DeviceTransport.wifi : DeviceTransport.none,
      isAutomatic: true,
      updatedAt: DateTime.now(),
      lastError: error,
    );
    _connectionControllers[deviceId]?.add(state);
  }
}
