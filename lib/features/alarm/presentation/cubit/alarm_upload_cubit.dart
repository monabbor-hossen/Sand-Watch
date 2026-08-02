import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/alarm_models.dart';
import '../../domain/services/audio_processing_service.dart';

class AlarmUploadCubit extends Cubit<AlarmUploadTask?> {
  AlarmUploadCubit(this._audioProcessingService) : super(null);

  final AudioProcessingService _audioProcessingService;
  final Uuid _uuid = const Uuid();

  Future<void> pickFile(String deviceId) async {
    final taskId = _uuid.v4();
    emit(AlarmUploadTask(
      taskId: taskId,
      deviceId: deviceId,
      state: UploadTaskState.picking,
    ));

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        emit(state!.copyWith(
          state: UploadTaskState.trimming,
          sourceFilePath: result.files.single.path,
        ));
      } else {
        // User canceled
        emit(null);
      }
    } catch (e) {
      emit(state!.copyWith(
        state: UploadTaskState.failed,
        errorMessage: 'Failed to pick file: $e',
      ));
    }
  }

  Future<void> processAndUpload(Duration startTime, Duration endTime) async {
    if (state == null || state!.sourceFilePath == null) return;

    emit(state!.copyWith(state: UploadTaskState.processing));

    final result = await _audioProcessingService.trimAndCompress(
      sourcePath: state!.sourceFilePath!,
      startTime: startTime,
      endTime: endTime,
    );

    switch (result) {
      case Success(value: final processedPath):
        emit(state!.copyWith(
          state: UploadTaskState.transferring,
          processedFilePath: processedPath,
        ));
        await _simulateTransfer();
      case Error(failure: final f):
        emit(state!.copyWith(
          state: UploadTaskState.failed,
          errorMessage: f.message,
        ));
    }
  }

  Future<void> _simulateTransfer() async {
    for (int i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      emit(state!.copyWith(progress: i / 10.0));
    }

    emit(state!.copyWith(state: UploadTaskState.verifying));
    await Future<void>.delayed(const Duration(seconds: 1));

    emit(state!.copyWith(state: UploadTaskState.completed));
  }

  void reset() {
    if (state?.processedFilePath != null) {
      _audioProcessingService.cleanup(state!.processedFilePath!);
    }
    emit(null);
  }
}
