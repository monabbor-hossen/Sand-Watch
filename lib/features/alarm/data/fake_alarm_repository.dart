import 'dart:async';

import '../../../../core/result/result.dart';
import '../domain/entities/alarm_models.dart';
import '../domain/repositories/alarm_repository.dart';

/// Demo-mode alarm repository with one pre-loaded alarm tune.
class FakeAlarmRepository implements AlarmRepository {
  final List<AlarmTune> _tunes = [
    AlarmTune(
      id: 'alarm-001',
      ownerId: 'demo-user',
      name: 'Classic Chime',
      originalFileName: 'classic_chime.mp3',
      durationSeconds: 8,
      fileSizeBytes: 32768,
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
      checksum: 'abc123def456',
    ),
  ];

  @override
  Stream<List<AlarmTune>> watchAlarmTunes(String userId) async* {
    yield List.unmodifiable(_tunes);
  }

  @override
  Stream<AlarmUploadTask> uploadAlarmTune({
    required String userId,
    required String localFilePath,
    required String tuneName,
    required List<String> targetDeviceIds,
  }) async* {
    final tune = AlarmTune(
      id: 'alarm-${_tunes.length + 1}',
      ownerId: userId,
      name: tuneName,
      originalFileName: localFilePath.split('/').last,
      durationSeconds: 15,
      fileSizeBytes: 61440,
      isActive: false,
      createdAt: DateTime.now(),
    );
    _tunes.add(tune);

    for (final deviceId in targetDeviceIds) {
      final taskId = '$deviceId-${tune.id}';
      // Simulate upload stages with delays.
      final stages = [
        (AlarmUploadStatus.validating, null),
        (AlarmUploadStatus.processing, null),
        (AlarmUploadStatus.uploading, 30),
        (AlarmUploadStatus.uploading, 70),
        (AlarmUploadStatus.waitingForDevice, null),
        (AlarmUploadStatus.deviceDownloading, null),
        (AlarmUploadStatus.savingToFlash, null),
        (AlarmUploadStatus.verifying, null),
        (AlarmUploadStatus.completed, null),
      ];

      for (final (status, progress) in stages) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        yield AlarmUploadTask(
          taskId: taskId,
          alarmTuneId: tune.id,
          deviceId: deviceId,
          deviceName: deviceId,
          status: status,
          startedAt: DateTime.now(),
          progressPercent: progress,
          completedAt: status == AlarmUploadStatus.completed
              ? DateTime.now()
              : null,
        );
      }
    }
  }

  @override
  Future<Result<void>> deleteAlarmTune({required String tuneId}) async {
    _tunes.removeWhere((t) => t.id == tuneId);
    return const Success(null);
  }

  @override
  Future<Result<void>> cancelUpload({required String taskId}) async {
    return const Success(null);
  }
}
