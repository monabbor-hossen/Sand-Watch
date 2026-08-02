import '../../../../core/result/result.dart';
import '../entities/device_models.dart';

/// Contract for device data operations.
///
/// Implementations: [FakeDeviceRepository] (demo), [FirebaseDeviceRepository] (Phase 10).
abstract interface class DeviceRepository {
  /// Live stream of all devices owned by [userId].
  Stream<List<HourglassDevice>> watchDevices(String userId);

  /// Live telemetry stream for one device.
  Stream<DeviceTelemetry> watchTelemetry(String deviceId);

  /// Fetch one device snapshot.
  Future<Result<HourglassDevice>> getDevice(String deviceId);

  /// Force a refresh of the device list (e.g., pull-to-refresh).
  Future<Result<void>> refresh(String userId);

  /// Register ownership of a newly claimed device.
  Future<Result<HourglassDevice>> addDevice({
    required String userId,
    required String claimCode,
    required String name,
    String? roomName,
  });

  /// Remove a device from the user's account.
  Future<Result<void>> removeDevice({
    required String userId,
    required String deviceId,
  });

  /// Rename a device.
  Future<Result<void>> updateDeviceName({
    required String deviceId,
    required String name,
  });

  /// Change the room assignment.
  Future<Result<void>> updateDeviceRoom({
    required String deviceId,
    String? roomName,
  });

  /// Apply a command to update the simulated state of the device.
  void applyCommand(String deviceId, dynamic command);
}
