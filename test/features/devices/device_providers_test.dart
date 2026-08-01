import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/app/providers.dart';
import 'package:smart_hourglass/core/config/app_environment.dart';
import 'package:smart_hourglass/core/errors/failure.dart';
import 'package:smart_hourglass/features/devices/data/repositories/fake_device_repository.dart';
import 'package:smart_hourglass/features/devices/domain/entities/device_models.dart';
import 'package:smart_hourglass/features/devices/presentation/providers/device_providers.dart';

const _demoEnv = AppEnvironment(
  name: EnvironmentName.development,
  backendType: BackendType.firebase,
  demoMode: true,
  useFirebaseEmulators: false,
  apiBaseUrl: '',
  mqttHost: '',
  mqttTlsPort: 8883,
  mqttWebSocketUrl: '',
  featureFlags: {},
);

/// Creates a container with the demo environment AND a pre-built
/// FakeDeviceRepository so tests can directly call repository methods
/// without going through the full authentication chain.
ProviderContainer _makeContainer() {
  final fakeRepo = FakeDeviceRepository();
  return ProviderContainer(
    overrides: [
      environmentProvider.overrideWithValue(_demoEnv),
      deviceRepositoryProvider.overrideWithValue(fakeRepo),
    ],
  );
}

void main() {
  group('FakeDeviceRepository', () {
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

  group('deviceTelemetryProvider (demo mode)', () {
    test('emits telemetry for HG-000001', () async {
      final container = _makeContainer();
      addTearDown(container.dispose);

      final telemetry = await container
          .read(deviceTelemetryProvider('HG-000001').future)
          .timeout(const Duration(seconds: 5));

      expect(telemetry.deviceId, 'HG-000001');
      expect(telemetry.temperatureCelsius, isPositive);
      expect(telemetry.humidityPercent, isPositive);
    });

    test('HG-000001 has a running timer', () async {
      final container = _makeContainer();
      addTearDown(container.dispose);

      final telemetry = await container
          .read(deviceTelemetryProvider('HG-000001').future)
          .timeout(const Duration(seconds: 5));

      expect(telemetry.timer.status, DeviceTimerStatus.running);
    });

    test('HG-000003 emits cached telemetry (offline device)', () async {
      final container = _makeContainer();
      addTearDown(container.dispose);

      final telemetry = await container
          .read(deviceTelemetryProvider('HG-000003').future)
          .timeout(const Duration(seconds: 5));

      expect(telemetry.isCached, isTrue);
    });

    test(
      'per-device family providers are independent — different device IDs',
      () async {
        final container = _makeContainer();
        addTearDown(container.dispose);

        final results = await Future.wait([
          container
              .read(deviceTelemetryProvider('HG-000001').future)
              .timeout(const Duration(seconds: 5)),
          container
              .read(deviceTelemetryProvider('HG-000002').future)
              .timeout(const Duration(seconds: 5)),
        ]);

        expect(results[0].deviceId, 'HG-000001');
        expect(results[1].deviceId, 'HG-000002');
        // Per-device isolation: reading one never contaminates the other.
        expect(results[0].deviceId, isNot(equals(results[1].deviceId)));
      },
    );
  });
}
