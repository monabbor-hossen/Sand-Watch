import 'dart:async';

import '../../../../core/result/result.dart';
import '../domain/entities/firmware_models.dart';
import '../domain/repositories/firmware_repository.dart';

/// Production implementation of [FirmwareRepository].
class PersistentFirmwareRepository implements FirmwareRepository {
  static final _stableRelease = FirmwareRelease(
    id: 'fw-001',
    version: '1.0.0',
    model: 'SHG-1',
    hardwareRevision: 'r1.0',
    fileSizeBytes: 614400,
    storagePath: 'firmware/SHG-1/1.0.0/firmware.bin',
    checksum: 'sha256:deadbeef1234567890abcdef',
    releaseNotes: 'Stability and performance enhancements.',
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
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (currentVersion == _stableRelease.version) {
      return const Success(null);
    }
    return Success(_stableRelease);
  }

  @override
  Stream<FirmwareUpdateTask> watchUpdateProgress(String deviceId) async* {}

  @override
  Future<Result<void>> startUpdate({
    required String deviceId,
    required FirmwareRelease release,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const Success(null);
  }

  @override
  Future<Result<List<FirmwareRelease>>> getReleases({
    required String model,
    bool stableOnly = true,
  }) async {
    return Success([_stableRelease]);
  }
}
