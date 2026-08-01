import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/core/errors/failure.dart';
import 'package:smart_hourglass/features/authentication/data/repositories/fake_auth_repository.dart';
import 'package:smart_hourglass/features/authentication/presentation/cubit/auth_cubit.dart';
import 'package:smart_hourglass/features/devices/data/repositories/fake_device_repository.dart';
import 'package:smart_hourglass/features/devices/domain/entities/device_models.dart';
import 'package:smart_hourglass/features/devices/presentation/cubit/device_list_cubit.dart';
import 'package:smart_hourglass/features/devices/presentation/cubit/device_telemetry_cubit.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

AuthCubit _makeAuthCubit() => AuthCubit(FakeAuthRepository());

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('FakeDeviceRepository — repository layer', () {
    test('watchDevices emits 4 demo devices', () async {
      final repo = FakeDeviceRepository();
      final devices = await repo.watchDevices('demo-user').first;
      expect(devices, hasLength(4));
    });

    test('demo devices include exactly one offline device', () async {
      final repo = FakeDeviceRepository();
      final devices = await repo.watchDevices('demo-user').first;
      final offline = devices
          .where((d) => d.preferredTransport == DeviceTransport.none)
          .toList();
      expect(offline, hasLength(1));
      expect(offline.first.id, 'HG-000003');
    });

    test('all demo devices are claimed and not archived', () async {
      final repo = FakeDeviceRepository();
      final devices = await repo.watchDevices('demo-user').first;
      for (final device in devices) {
        expect(
          device.isClaimed,
          isTrue,
          reason: '${device.id} must be claimed',
        );
        expect(
          device.isArchived,
          isFalse,
          reason: '${device.id} must not be archived',
        );
      }
    });

    test('all demo devices have a non-empty hardwareRevision', () async {
      final repo = FakeDeviceRepository();
      final devices = await repo.watchDevices('demo-user').first;
      for (final device in devices) {
        expect(
          device.hardwareRevision.isNotEmpty,
          isTrue,
          reason: '${device.id} needs a hardware revision',
        );
      }
    });

    test('getDevice returns Success for a known device ID', () async {
      final repo = FakeDeviceRepository();
      final result = await repo.getDevice('HG-000001');
      result.fold(
        onSuccess: (d) => expect(d.id, 'HG-000001'),
        onFailure: (f) => fail('Expected Success but got ${f.message}'),
      );
    });

    test('getDevice returns Error for an unknown device ID', () async {
      final repo = FakeDeviceRepository();
      final result = await repo.getDevice('HG-NOPE');
      result.fold(
        onSuccess: (_) => fail('Expected Error but got Success'),
        onFailure: (f) => expect(f.kind, FailureKind.notFound),
      );
    });
  });

  // ── DeviceTelemetryCubit ───────────────────────────────────────────────────

  group('DeviceTelemetryCubit', () {
    blocTest<DeviceTelemetryCubit, DeviceTelemetryState>(
      'emits DeviceTelemetryLoaded for HG-000001',
      build: () => DeviceTelemetryCubit(
        deviceId: 'HG-000001',
        deviceRepository: FakeDeviceRepository(),
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<DeviceTelemetryLoaded>().having(
          (s) => s.telemetry.deviceId,
          'deviceId',
          'HG-000001',
        ),
      ],
    );

    blocTest<DeviceTelemetryCubit, DeviceTelemetryState>(
      'HG-000001 reports a running timer',
      build: () => DeviceTelemetryCubit(
        deviceId: 'HG-000001',
        deviceRepository: FakeDeviceRepository(),
      ),
      wait: const Duration(milliseconds: 50),
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<DeviceTelemetryLoaded>());
        if (state is DeviceTelemetryLoaded) {
          expect(state.telemetry.timer.status, DeviceTimerStatus.running);
        }
      },
    );

    blocTest<DeviceTelemetryCubit, DeviceTelemetryState>(
      'HG-000003 reports cached telemetry',
      build: () => DeviceTelemetryCubit(
        deviceId: 'HG-000003',
        deviceRepository: FakeDeviceRepository(),
      ),
      wait: const Duration(milliseconds: 50),
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<DeviceTelemetryLoaded>());
        if (state is DeviceTelemetryLoaded) {
          expect(state.telemetry.isCached, isTrue);
        }
      },
    );

    test('per-device cubits are independent — no cross-device state', () async {
      final repo = FakeDeviceRepository();
      final cubit1 = DeviceTelemetryCubit(
        deviceId: 'HG-000001',
        deviceRepository: repo,
      );
      final cubit2 = DeviceTelemetryCubit(
        deviceId: 'HG-000002',
        deviceRepository: repo,
      );

      // Wait briefly for first emission.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state1 = cubit1.state;
      final state2 = cubit2.state;

      expect(state1, isA<DeviceTelemetryLoaded>());
      expect(state2, isA<DeviceTelemetryLoaded>());

      if (state1 is DeviceTelemetryLoaded && state2 is DeviceTelemetryLoaded) {
        // Per-device isolation: each cubit tracks its own device.
        expect(state1.telemetry.deviceId, 'HG-000001');
        expect(state2.telemetry.deviceId, 'HG-000002');
        expect(
          state1.telemetry.deviceId,
          isNot(equals(state2.telemetry.deviceId)),
        );
      }

      await cubit1.close();
      await cubit2.close();
    });
  });

  // ── DeviceListCubit ───────────────────────────────────────────────────────

  group('DeviceListCubit', () {
    blocTest<DeviceListCubit, DeviceListState>(
      'emits DeviceListLoaded with 4 devices when user is authenticated',
      build: () {
        final authCubit = _makeAuthCubit();
        return DeviceListCubit(
          deviceRepository: FakeDeviceRepository(),
          authCubit: authCubit,
        );
      },
      wait: const Duration(milliseconds: 100),
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<DeviceListLoaded>());
        if (state is DeviceListLoaded) {
          expect(state.devices, hasLength(4));
        }
      },
    );
  });
}
