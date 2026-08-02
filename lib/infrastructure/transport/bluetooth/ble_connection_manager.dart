import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import '../connection_manager/device_connection_manager.dart';
import '../protocol/device_protocol.dart';

class BleConnectionManager implements DeviceConnectionManager {
  final _uuid = const Uuid();
  
  // Track active connections by our internal device ID
  final Map<String, BluetoothDevice> _connectedDevices = {};
  
  // Expose state streams
  final Map<String, StreamController<DeviceConnectionState>> _connectionControllers = {};
  final Map<String, StreamController<DeviceTelemetry>> _telemetryControllers = {};
  
  // Track subscriptions so we can clean them up
  final Map<String, StreamSubscription> _bleStateSubs = {};
  final Map<String, StreamSubscription> _telemetrySubs = {};

  @override
  Stream<DeviceConnectionState> watchConnection(String deviceId) {
    final controller = _connectionControllers.putIfAbsent(
      deviceId,
      () => StreamController<DeviceConnectionState>.broadcast(),
    );
    
    // Initial state
    final isConnected = _connectedDevices.containsKey(deviceId);
    controller.add(
      DeviceConnectionState(
        deviceId: deviceId,
        status: isConnected ? DeviceConnectionStatus.connected : DeviceConnectionStatus.disconnected,
        activeTransport: isConnected ? DeviceTransport.bluetooth : DeviceTransport.none,
        isAutomatic: true,
        updatedAt: DateTime.now(),
      ),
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
    // 1. Ensure Bluetooth is ON
    if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) {
      _updateConnectionState(device.id, DeviceConnectionStatus.unavailable, 'Bluetooth is turned off');
      return;
    }

    _updateConnectionState(device.id, DeviceConnectionStatus.connecting);

    // 2. Scan for the specific device by name or MAC address
    // In production, you'd match the `device.serialNumber` or MAC address.
    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(DeviceProtocol.serviceUuid)],
        timeout: const Duration(seconds: 15),
      );

      final subscription = FlutterBluePlus.scanResults.listen((results) async {
        for (ScanResult r in results) {
          // If we find our device (matching ID/Serial logic would go here)
          if (r.device.advName.contains('Hourglass') || r.device.advName.contains(device.serialNumber)) {
            FlutterBluePlus.stopScan();
            await _connectToPeripheral(device.id, r.device);
            break;
          }
        }
      });
      
      // Stop scan after 15s if not found
      Future.delayed(const Duration(seconds: 15), () {
        subscription.cancel();
        if (!_connectedDevices.containsKey(device.id)) {
          _updateConnectionState(device.id, DeviceConnectionStatus.disconnected, 'Device not found');
        }
      });
    } catch (e) {
      _updateConnectionState(device.id, DeviceConnectionStatus.disconnected, e.toString());
    }
  }

  Future<void> _connectToPeripheral(String deviceId, BluetoothDevice bleDevice) async {
    try {
      await bleDevice.connect(
        timeout: const Duration(seconds: 10),
        license: License.nonprofit,
      );
      _connectedDevices[deviceId] = bleDevice;
      
      // Listen to connection state changes
      _bleStateSubs[deviceId]?.cancel();
      _bleStateSubs[deviceId] = bleDevice.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _updateConnectionState(deviceId, DeviceConnectionStatus.disconnected);
          _connectedDevices.remove(deviceId);
        }
      });

      _updateConnectionState(deviceId, DeviceConnectionStatus.connected);
      
      // Discover services and subscribe to telemetry
      await _setupTelemetrySubscription(deviceId, bleDevice);
      
    } catch (e) {
      _updateConnectionState(deviceId, DeviceConnectionStatus.disconnected, e.toString());
    }
  }

  Future<void> _setupTelemetrySubscription(String deviceId, BluetoothDevice bleDevice) async {
    final services = await bleDevice.discoverServices();
    for (BluetoothService service in services) {
      if (service.uuid.toString().toUpperCase() == DeviceProtocol.serviceUuid) {
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          if (characteristic.uuid.toString().toUpperCase() == DeviceProtocol.telemetryCharacteristicUuid) {
            await characteristic.setNotifyValue(true);
            
            _telemetrySubs[deviceId]?.cancel();
            _telemetrySubs[deviceId] = characteristic.lastValueStream.listen((value) {
              if (value.isNotEmpty) {
                final telemetry = DeviceProtocol.decodeTelemetry(deviceId, value);
                if (telemetry != null) {
                  _telemetryControllers[deviceId]?.add(telemetry);
                }
              }
            });
            return;
          }
        }
      }
    }
  }

  @override
  Future<void> disconnect(String deviceId) async {
    final bleDevice = _connectedDevices[deviceId];
    if (bleDevice != null) {
      await bleDevice.disconnect();
      _connectedDevices.remove(deviceId);
      _bleStateSubs[deviceId]?.cancel();
      _telemetrySubs[deviceId]?.cancel();
    }
    _updateConnectionState(deviceId, DeviceConnectionStatus.disconnected);
  }

  @override
  Future<CommandResult> sendCommand(String deviceId, DeviceCommand command) async {
    final bleDevice = _connectedDevices[deviceId];
    if (bleDevice == null || !bleDevice.isConnected) {
      return CommandResult(
        acknowledgement: DeviceCommandAcknowledgement(
          protocolVersion: 1,
          commandId: _uuid.v4(),
          deviceId: deviceId,
          status: CommandStatus.failed,
          timestamp: DateTime.now().toUtc(),
        ),
        transport: DeviceTransport.bluetooth,
      );
    }

    try {
      final services = await bleDevice.discoverServices();
      for (BluetoothService service in services) {
        if (service.uuid.toString().toUpperCase() == DeviceProtocol.serviceUuid) {
          for (BluetoothCharacteristic characteristic in service.characteristics) {
            if (characteristic.uuid.toString().toUpperCase() == DeviceProtocol.commandCharacteristicUuid) {
              final payload = DeviceProtocol.encodeCommand(command);
              await characteristic.write(payload, withoutResponse: false);
              
              return CommandResult(
                acknowledgement: DeviceCommandAcknowledgement(
                  protocolVersion: 1,
                  commandId: _uuid.v4(),
                  deviceId: deviceId,
                  status: CommandStatus.executed,
                  timestamp: DateTime.now().toUtc(),
                ),
                transport: DeviceTransport.bluetooth,
              );
            }
          }
        }
      }
    } catch (e) {
      // Ignored for brevity
    }

    return CommandResult(
      acknowledgement: DeviceCommandAcknowledgement(
        protocolVersion: 1,
        commandId: _uuid.v4(),
        deviceId: deviceId,
        status: CommandStatus.failed,
        timestamp: DateTime.now().toUtc(),
      ),
      transport: DeviceTransport.bluetooth,
    );
  }
  
  void _updateConnectionState(String deviceId, DeviceConnectionStatus status, [String? error]) {
    final state = DeviceConnectionState(
      deviceId: deviceId,
      status: status,
      activeTransport: status == DeviceConnectionStatus.connected ? DeviceTransport.bluetooth : DeviceTransport.none,
      isAutomatic: true,
      updatedAt: DateTime.now(),
      lastError: error,
    );
    _connectionControllers[deviceId]?.add(state);
  }
}
