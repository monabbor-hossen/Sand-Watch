import 'dart:async';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/device_models.dart';
import '../../domain/repositories/device_repository.dart';

/// Demo-mode device repository — four realistic demo devices with live telemetry.
///
/// Telemetry values update every 2 seconds to simulate real device data.
class FakeDeviceRepository implements DeviceRepository {
  static const _capabilities = DeviceCapabilities(
    supportsBle: true,
    supportsHotspot: true,
    supportsCloud: true,
    supportsAlarmUpload: true,
    supportsOta: true,
  );

  late final List<HourglassDevice> _devices = [
    _device(
      'HG-000001',
      'Living Room',
      DeviceTransport.cloud,
      roomName: 'Living Room',
    ),
    _device(
      'HG-000002',
      'Bedroom',
      DeviceTransport.bluetooth,
      roomName: 'Bedroom',
    ),
    _device('HG-000003', 'Office', DeviceTransport.none, roomName: 'Office'),
    _device('HG-000004', 'Study', DeviceTransport.hotspot, roomName: 'Study'),
  ];

  static HourglassDevice _device(
    String id,
    String name,
    DeviceTransport transport, {
    String? roomName,
  }) {
    return HourglassDevice(
      id: id,
      serialNumber: id.replaceFirst('HG-', 'SHG-26-'),
      ownerId: 'demo-user',
      name: name,
      roomName: roomName,
      model: 'SHG-1',
      hardwareRevision: 'r1.0',
      firmwareVersion: '0.9.0-demo',
      capabilities: _capabilities,
      lastSeenAt: DateTime.now(),
      preferredTransport: transport,
      isClaimed: true,
      isArchived: false,
    );
  }

  @override
  Stream<List<HourglassDevice>> watchDevices(String userId) async* {
    yield List.unmodifiable(_devices);
  }

  @override
  Stream<DeviceTelemetry> watchTelemetry(String deviceId) {
    // Use a StreamController so we can emit an initial value synchronously and
    // then schedule periodic updates. This pattern ensures:
    // 1. The first event is available immediately (no 2s wait in tests).
    // 2. The periodic Timer is stored and cancelled on StreamSubscription.cancel(),
    //    preventing pending-timer leaks in Flutter widget tests.
    late StreamController<DeviceTelemetry> controller;
    Timer? timer;
    var tick = 0;

    DeviceTelemetry buildTelemetry(int t) {
      final isOffline = deviceId == 'HG-000003';
      final isRunning = deviceId == 'HG-000001';
      final isPaused = deviceId == 'HG-000002';
      return DeviceTelemetry(
        deviceId: deviceId,
        temperatureCelsius: 23.4 + ((t % 5) * 0.1),
        humidityPercent: 48.0 + (t % 3),
        orientation: isOffline ? 'Unknown' : 'Upright',
        signalStrength: isOffline ? 0 : -52 - (t % 4),
        timer: DeviceTimerState(
          status: isRunning
              ? DeviceTimerStatus.running
              : isPaused
              ? DeviceTimerStatus.paused
              : DeviceTimerStatus.idle,
          configuredDuration: const Duration(minutes: 10),
          remaining: isRunning
              ? Duration(seconds: 504 - (t % 120))
              : isPaused
              ? const Duration(minutes: 3, seconds: 42)
              : const Duration(minutes: 10),
          expectedCompletionAt: isRunning
              ? DateTime.now().add(Duration(seconds: 504 - (t % 120)))
              : null,
        ),
        measuredAt: DateTime.now(),
        isCached: isOffline,
      );
    }

    controller = StreamController<DeviceTelemetry>(
      onListen: () {
        // Emit tick 0 immediately so tests don't have to wait for the timer.
        controller.add(buildTelemetry(tick++));
        timer = Timer.periodic(const Duration(seconds: 2), (_) {
          if (!controller.isClosed) {
            controller.add(buildTelemetry(tick++));
          }
        });
      },
      onCancel: () {
        timer?.cancel();
        timer = null;
        controller.close();
      },
    );

    return controller.stream;
  }

  @override
  Future<Result<HourglassDevice>> getDevice(String deviceId) async {
    try {
      final device = _devices.firstWhere((d) => d.id == deviceId);
      return Success(device);
    } catch (_) {
      return Error(
        Failure(
          kind: FailureKind.notFound,
          message: 'Device $deviceId not found.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> refresh(String userId) async {
    return const Success(null);
  }

  @override
  Future<Result<HourglassDevice>> addDevice({
    required String userId,
    required String claimCode,
    required String name,
    String? roomName,
  }) async {
    final id = 'HG-DEMO${_devices.length + 1}';
    final device = _device(id, name, DeviceTransport.cloud, roomName: roomName);
    _devices.add(device);
    return Success(device);
  }

  @override
  Future<Result<void>> removeDevice({
    required String userId,
    required String deviceId,
  }) async {
    _devices.removeWhere((d) => d.id == deviceId);
    return const Success(null);
  }

  @override
  Future<Result<void>> updateDeviceName({
    required String deviceId,
    required String name,
  }) async {
    final idx = _devices.indexWhere((d) => d.id == deviceId);
    if (idx == -1) {
      return Error(
        Failure(kind: FailureKind.notFound, message: 'Device not found.'),
      );
    }
    _devices[idx] = HourglassDevice(
      id: _devices[idx].id,
      serialNumber: _devices[idx].serialNumber,
      ownerId: _devices[idx].ownerId,
      name: name,
      roomName: _devices[idx].roomName,
      model: _devices[idx].model,
      hardwareRevision: _devices[idx].hardwareRevision,
      firmwareVersion: _devices[idx].firmwareVersion,
      capabilities: _devices[idx].capabilities,
      lastSeenAt: _devices[idx].lastSeenAt,
      preferredTransport: _devices[idx].preferredTransport,
      isClaimed: _devices[idx].isClaimed,
      isArchived: _devices[idx].isArchived,
    );
    return const Success(null);
  }

  @override
  Future<Result<void>> updateDeviceRoom({
    required String deviceId,
    String? roomName,
  }) async {
    final idx = _devices.indexWhere((d) => d.id == deviceId);
    if (idx == -1) {
      return Error(
        Failure(kind: FailureKind.notFound, message: 'Device not found.'),
      );
    }
    _devices[idx] = HourglassDevice(
      id: _devices[idx].id,
      serialNumber: _devices[idx].serialNumber,
      ownerId: _devices[idx].ownerId,
      name: _devices[idx].name,
      roomName: roomName,
      model: _devices[idx].model,
      hardwareRevision: _devices[idx].hardwareRevision,
      firmwareVersion: _devices[idx].firmwareVersion,
      capabilities: _devices[idx].capabilities,
      lastSeenAt: _devices[idx].lastSeenAt,
      preferredTransport: _devices[idx].preferredTransport,
      isClaimed: _devices[idx].isClaimed,
      isArchived: _devices[idx].isArchived,
    );
    return const Success(null);
  }

  @override
  void applyCommand(String deviceId, dynamic command) {
    // Fake implementation doesn't manage active timer state
  }
}
