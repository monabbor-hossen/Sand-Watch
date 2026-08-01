import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/device_models.dart';
import '../../domain/repositories/device_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class DeviceTelemetryState extends Equatable {
  const DeviceTelemetryState();

  @override
  List<Object?> get props => [];
}

final class DeviceTelemetryInitial extends DeviceTelemetryState {
  const DeviceTelemetryInitial();
}

final class DeviceTelemetryLoaded extends DeviceTelemetryState {
  const DeviceTelemetryLoaded(this.telemetry);

  final DeviceTelemetry telemetry;

  @override
  List<Object?> get props => [telemetry];
}

final class DeviceTelemetryError extends DeviceTelemetryState {
  const DeviceTelemetryError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Streams live [DeviceTelemetry] for a single device, identified by [deviceId].
///
/// Each [DeviceCard] / [DeviceSummaryCard] creates its own [DeviceTelemetryCubit]
/// via [BlocProvider]. This guarantees complete per-device isolation — changing
/// one device's telemetry state never triggers a rebuild on another device's
/// widget. This mirrors what `StreamProvider.family` did in Riverpod.
class DeviceTelemetryCubit extends Cubit<DeviceTelemetryState> {
  DeviceTelemetryCubit({
    required this.deviceId,
    required DeviceRepository deviceRepository,
  }) : super(const DeviceTelemetryInitial()) {
    _subscription = deviceRepository.watchTelemetry(deviceId).listen(
      (telemetry) => emit(DeviceTelemetryLoaded(telemetry)),
      onError: (Object error) => emit(DeviceTelemetryError(error.toString())),
    );
  }

  final String deviceId;
  late final StreamSubscription<DeviceTelemetry> _subscription;

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
