import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../device_control/domain/entities/device_command.dart';
import '../../../devices/domain/entities/device_models.dart';
import '../../../devices/domain/repositories/device_repository.dart';
import '../../../../infrastructure/transport/connection_manager/device_connection_manager.dart';

// ── States ─────────────────────────────────────────────────────────────────────

sealed class DeviceDetailState extends Equatable {
  const DeviceDetailState();

  @override
  List<Object?> get props => [];
}

final class DeviceDetailInitial extends DeviceDetailState {
  const DeviceDetailInitial();
}

final class DeviceDetailLoading extends DeviceDetailState {
  const DeviceDetailLoading();
}

final class DeviceDetailLoaded extends DeviceDetailState {
  const DeviceDetailLoaded({
    required this.device,
    required this.telemetry,
    this.pendingCommand,
    this.lastCommandResult,
    this.lastCommandError,
  });

  final HourglassDevice device;
  final DeviceTelemetry telemetry;

  /// Non-null while a command is in flight.
  final String? pendingCommand;

  /// Non-null after the last command settled.
  final CommandResult? lastCommandResult;
  final String? lastCommandError;

  bool get isCommandPending => pendingCommand != null;

  DeviceDetailLoaded copyWith({
    HourglassDevice? device,
    DeviceTelemetry? telemetry,
    String? pendingCommand,
    CommandResult? lastCommandResult,
    String? lastCommandError,
    bool clearPending = false,
    bool clearCommandResult = false,
    bool clearError = false,
  }) {
    return DeviceDetailLoaded(
      device: device ?? this.device,
      telemetry: telemetry ?? this.telemetry,
      pendingCommand: clearPending ? null : pendingCommand ?? this.pendingCommand,
      lastCommandResult: clearCommandResult
          ? null
          : lastCommandResult ?? this.lastCommandResult,
      lastCommandError:
          clearError ? null : lastCommandError ?? this.lastCommandError,
    );
  }

  @override
  List<Object?> get props => [
    device,
    telemetry,
    pendingCommand,
    lastCommandResult,
    lastCommandError,
  ];
}

final class DeviceDetailError extends DeviceDetailState {
  const DeviceDetailError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ──────────────────────────────────────────────────────────────────────

/// Manages the Device Detail screen for a single [HourglassDevice].
///
/// Combines:
/// * Live [DeviceTelemetry] from [DeviceRepository.watchTelemetry]
/// * Device metadata snapshot from [DeviceRepository.getDevice]
/// * Command dispatch via [DeviceConnectionManager.sendCommand]
class DeviceDetailCubit extends Cubit<DeviceDetailState> {
  DeviceDetailCubit({
    required this.deviceId,
    required DeviceRepository deviceRepository,
    required DeviceConnectionManager connectionManager,
  })  : _repo = deviceRepository,
        _connectionManager = connectionManager,
        super(const DeviceDetailLoading()) {
    _init();
  }

  final String deviceId;
  final DeviceRepository _repo;
  final DeviceConnectionManager _connectionManager;

  StreamSubscription<DeviceTelemetry>? _telemetrySub;

  Future<void> _init() async {
    // Fetch the device snapshot first.
    final result = await _repo.getDevice(deviceId);
    if (isClosed) return;

    result.fold(
      onSuccess: (device) {
        // Start streaming telemetry only after we have the device object.
        _telemetrySub = _repo.watchTelemetry(deviceId).listen(
          (telemetry) {
            if (isClosed) return;
            final current = state;
            if (current is DeviceDetailLoaded) {
              emit(current.copyWith(telemetry: telemetry));
            } else {
              emit(DeviceDetailLoaded(device: device, telemetry: telemetry));
            }
          },
          onError: (Object error) {
            if (!isClosed) emit(DeviceDetailError(error.toString()));
          },
        );
      },
      onFailure: (failure) {
        if (!isClosed) emit(DeviceDetailError(failure.message));
      },
    );
  }

  /// Dispatches a [DeviceCommand] and updates [DeviceDetailLoaded.pendingCommand].
  Future<void> sendCommand(DeviceCommand command) async {
    final current = state;
    if (current is! DeviceDetailLoaded) return;
    if (current.isCommandPending) return; // debounce

    emit(current.copyWith(pendingCommand: command.type, clearError: true));

    try {
      final result = await _connectionManager.sendCommand(deviceId, command);

      if (isClosed) return;
      final updated = state;
      if (updated is DeviceDetailLoaded) {
        emit(
          updated.copyWith(
            clearPending: true,
            lastCommandResult: result,
            clearError: true,
          ),
        );
      }
    } catch (e) {
      if (isClosed) return;
      final updated = state;
      if (updated is DeviceDetailLoaded) {
        emit(
          updated.copyWith(
            clearPending: true,
            lastCommandError: e.toString(),
          ),
        );
      }
    }
  }

  void clearCommandFeedback() {
    final current = state;
    if (current is DeviceDetailLoaded) {
      emit(
        current.copyWith(
          clearCommandResult: true,
          clearError: true,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _telemetrySub?.cancel();
    return super.close();
  }
}
