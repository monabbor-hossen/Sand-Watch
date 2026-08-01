import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../domain/entities/device_models.dart';

// ── Current user ──────────────────────────────────────────────────────────────

/// Streams the signed-in [AppUser], or null if signed out.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).watchCurrentUser();
});

// ── Device list ───────────────────────────────────────────────────────────────

/// Streams the full list of devices owned by the current user.
///
/// Depends on [currentUserProvider] — emits an empty list when no user is signed in.
final deviceListProvider = StreamProvider<List<HourglassDevice>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.when(
    data: (user) {
      if (user == null) return const Stream.empty();
      return ref.watch(deviceRepositoryProvider).watchDevices(user.id);
    },
    loading: () => const Stream.empty(),
    error: (_, _) => const Stream.empty(),
  );
});

// ── Per-device connection state ───────────────────────────────────────────────

/// Streams the [DeviceConnectionState] for a single device.
///
/// Use [deviceConnectionProvider('HG-000001')] inside a widget to watch only
/// that device's connection — changing one device never affects another.
final deviceConnectionProvider =
    StreamProvider.family<DeviceConnectionState, String>((ref, deviceId) {
      return ref.watch(connectionManagerProvider).watchConnection(deviceId);
    });

// ── Per-device telemetry ──────────────────────────────────────────────────────

/// Streams live [DeviceTelemetry] for a single device.
///
/// Use [deviceTelemetryProvider('HG-000001')] — per-device isolation is
/// ensured by the family parameter.
final deviceTelemetryProvider = StreamProvider.family<DeviceTelemetry, String>((
  ref,
  deviceId,
) {
  return ref.watch(deviceRepositoryProvider).watchTelemetry(deviceId);
});
