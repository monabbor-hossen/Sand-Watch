import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../authentication/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/device_models.dart';
import '../../domain/repositories/device_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class DeviceListState extends Equatable {
  const DeviceListState();

  @override
  List<Object?> get props => [];
}

final class DeviceListInitial extends DeviceListState {
  const DeviceListInitial();
}

final class DeviceListLoading extends DeviceListState {
  const DeviceListLoading();
}

final class DeviceListLoaded extends DeviceListState {
  const DeviceListLoaded(this.devices);

  final List<HourglassDevice> devices;

  @override
  List<Object?> get props => [devices];
}

final class DeviceListError extends DeviceListState {
  const DeviceListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Streams the list of [HourglassDevice]s owned by the signed-in user.
///
/// Depends on [AuthCubit] to get the current user ID — subscribes to the
/// device stream immediately if a user is already authenticated. Emits an
/// empty [DeviceListLoaded] when the user signs out.
///
/// Provided at the screen/tab level via [BlocProvider] so the device list
/// lifetime matches the screen lifetime.
class DeviceListCubit extends Cubit<DeviceListState> {
  DeviceListCubit({
    required DeviceRepository deviceRepository,
    required AuthCubit authCubit,
  }) : _deviceRepository = deviceRepository,
       _authCubit = authCubit,
       super(const DeviceListInitial()) {
    // If the user is already authenticated, start streaming immediately.
    final authState = _authCubit.state;
    if (authState is AuthAuthenticated) {
      _subscribeToDevices(authState.user.id);
    } else {
      emit(const DeviceListLoading());
    }

    // Watch for future auth state changes (sign-in / sign-out).
    _authSubscription = _authCubit.stream.listen(_onAuthStateChanged);
  }

  final DeviceRepository _deviceRepository;
  final AuthCubit _authCubit;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<HourglassDevice>>? _deviceSubscription;

  void _onAuthStateChanged(AuthState authState) {
    _deviceSubscription?.cancel();
    switch (authState) {
      case AuthAuthenticated(:final user):
        _subscribeToDevices(user.id);
      case AuthUnauthenticated():
        emit(const DeviceListLoaded([]));
      case AuthInitial():
        emit(const DeviceListLoading());
      case AuthError(:final message):
        emit(DeviceListError(message));
    }
  }

  void _subscribeToDevices(String userId) {
    emit(const DeviceListLoading());
    _deviceSubscription = _deviceRepository.watchDevices(userId).listen(
      (devices) => emit(DeviceListLoaded(devices)),
      onError: (Object error) => emit(DeviceListError(error.toString())),
    );
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    _deviceSubscription?.cancel();
    return super.close();
  }
}
