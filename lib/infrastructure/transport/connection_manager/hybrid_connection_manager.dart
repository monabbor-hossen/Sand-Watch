import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../../features/device_control/domain/entities/device_command.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import '../bluetooth/ble_connection_manager.dart';
import '../wifi/wifi_connection_manager.dart';
import 'device_connection_manager.dart';

class HybridConnectionManager implements DeviceConnectionManager {
  HybridConnectionManager({
    required this.bleManager,
    required this.wifiManager,
  });

  final BleConnectionManager bleManager;
  final WifiConnectionManager wifiManager;

  @override
  Stream<DeviceConnectionState> watchConnection(String deviceId) {
    // Combine both streams. If either connects, emit connected.
    return Rx.combineLatest2(
      bleManager.watchConnection(deviceId),
      wifiManager.watchConnection(deviceId),
      (DeviceConnectionState bleState, DeviceConnectionState wifiState) {
        if (wifiState.isConnected) return wifiState;
        if (bleState.isConnected) return bleState;
        return bleState; // Default to BLE state if neither connected
      },
    );
  }

  @override
  Stream<DeviceTelemetry> watchTelemetry(String deviceId) {
    return Rx.merge([
      bleManager.watchTelemetry(deviceId),
      wifiManager.watchTelemetry(deviceId),
    ]);
  }

  @override
  Future<void> connect(
    HourglassDevice device, {
    DeviceTransport? manualTransport,
  }) async {
    final transport = manualTransport ?? device.preferredTransport;

    if (transport == DeviceTransport.wifi) {
      await wifiManager.connect(device);
      // Fallback to BLE if WiFi fails
      // In a robust implementation, you'd check watchConnection state.
    } else {
      await bleManager.connect(device);
    }
  }

  @override
  Future<void> disconnect(String deviceId) async {
    await bleManager.disconnect(deviceId);
    await wifiManager.disconnect(deviceId);
  }

  @override
  Future<CommandResult> sendCommand(String deviceId, DeviceCommand command) async {
    // Attempt WiFi first if connected, else BLE.
    // For simplicity, we just dispatch to both and return the first success.
    // A production app would check the active connection transport.
    
    // We'll try BLE first as a default.
    final bleResult = await bleManager.sendCommand(deviceId, command);
    if (bleResult.acknowledgement.status == CommandStatus.executed) {
      return bleResult;
    }
    
    // Fallback to WiFi
    return await wifiManager.sendCommand(deviceId, command);
  }
}
