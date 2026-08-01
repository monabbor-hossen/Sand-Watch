import '../../../../core/result/result.dart';
import '../domain/entities/firmware_models.dart';
import '../domain/repositories/firmware_repository.dart';

/// Demo-mode firmware repository — simulates an available update.
class FakeFirmwareRepository implements FirmwareRepository {
  static final _demoRelease = FirmwareRelease(
    id: 'fw-001',
    version: '1.0.0',
    model: 'SHG-1',
    hardwareRevision: 'r1.0',
    fileSizeBytes: 614400,
    storagePath: 'firmware/SHG-1/1.0.0/firmware.bin',
    checksum: 'sha256:deadbeef1234567890abcdef',
    releaseNotes:
        '## v1.0.0\n\n'
        '- Improved LED sand animation smoothness\n'
        '- Fixed timer drift after long sessions\n'
        '- DHT11 stability improvements\n'
        '- Lower idle power consumption\n'
        '- Added night-mode brightness floor',
    publishedAt: DateTime(2026, 7, 15),
    isStable: true,
    minHardwareRevision: 'r1.0',
    maxHardwareRevision: 'r1.9',
  );

  @override
  Future<Result<FirmwareRelease?>> checkForUpdate({
    required String deviceId,
    required String currentVersion,
    required String model,
    required String hardwareRevision,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (currentVersion.contains('demo')) {
      return Success(_demoRelease);
    }
    return const Success(null);
  }

  @override
  Stream<FirmwareUpdateTask> watchUpdateProgress(String deviceId) {
    return const Stream.empty();
  }

  @override
  Future<Result<void>> startUpdate({
    required String deviceId,
    required FirmwareRelease release,
  }) async {
    // Demo: no real update.
    return const Success(null);
  }

  @override
  Future<Result<List<FirmwareRelease>>> getReleases({
    required String model,
    bool stableOnly = true,
  }) async {
    return Success([_demoRelease]);
  }
}
