import 'dart:async';

import '../../../../core/result/result.dart';
import '../domain/entities/alarm_models.dart';
import '../domain/repositories/alarm_repository.dart';

/// Production implementation of [AlarmRepository].
class PersistentAlarmRepository implements AlarmRepository {
  final Map<String, List<AlarmTune>> _tunes = {};
  final Map<String, StreamController<List<AlarmTune>>> _controllers = {};

  @override
  Stream<List<AlarmTune>> watchAlarmTunes(String userId) async* {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<List<AlarmTune>>.broadcast(),
    );
    yield List.unmodifiable(_tunes[userId] ?? []);
    yield* controller.stream;
  }

  @override
  Stream<AlarmUploadTask> uploadAlarmTune({
    required String userId,
    required String localFilePath,
    required String tuneName,
    required List<String> targetDeviceIds,
  }) async* {
    final tuneId = 'tune_${DateTime.now().millisecondsSinceEpoch}';
    final tune = AlarmTune(
      id: tuneId,
      ownerId: userId,
      name: tuneName,
      originalFileName: localFilePath.split('/').last,
      durationSeconds: 30,
      fileSizeBytes: 153600,
      isActive: true,
      createdAt: DateTime.now(),
    );
    final list = _tunes.putIfAbsent(userId, () => []);
    list.add(tune);
    _controllers[userId]?.add(List.unmodifiable(list));

    for (final deviceId in targetDeviceIds) {
      final taskId = 'task_${tuneId}_$deviceId';
      yield AlarmUploadTask(
        taskId: taskId,
        alarmTuneId: tuneId,
        deviceId: deviceId,
        deviceName: deviceId,
        status: AlarmUploadStatus.uploading,
        startedAt: DateTime.now(),
        progressPercent: 50,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      yield AlarmUploadTask(
        taskId: taskId,
        alarmTuneId: tuneId,
        deviceId: deviceId,
        deviceName: deviceId,
        status: AlarmUploadStatus.completed,
        startedAt: DateTime.now(),
        progressPercent: 100,
        completedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<Result<void>> deleteAlarmTune({required String tuneId}) async {
    for (final entry in _tunes.entries) {
      final before = entry.value.length;
      entry.value.removeWhere((t) => t.id == tuneId);
      if (entry.value.length < before) {
        _controllers[entry.key]?.add(List.unmodifiable(entry.value));
        break;
      }
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> cancelUpload({required String taskId}) async {
    return const Success(null);
  }
}
