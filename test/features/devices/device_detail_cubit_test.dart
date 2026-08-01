import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/features/device_control/domain/entities/device_command.dart';
import 'package:smart_hourglass/features/devices/data/repositories/fake_device_repository.dart';
import 'package:smart_hourglass/features/devices/domain/entities/device_models.dart';
import 'package:smart_hourglass/features/devices/presentation/cubit/device_detail_cubit.dart';
import 'package:smart_hourglass/infrastructure/transport/connection_manager/fake_device_connection_manager.dart';

void main() {
  late FakeDeviceRepository repo;
  late FakeDeviceConnectionManager connectionManager;

  setUp(() async {
    repo = FakeDeviceRepository();
    connectionManager = FakeDeviceConnectionManager(repo);
    final deviceResult = await repo.getDevice('HG-000001');
    deviceResult.fold(
      onSuccess: (device) => connectionManager.connect(device),
      onFailure: (_) {},
    );
  });

  group('DeviceDetailCubit', () {
    blocTest<DeviceDetailCubit, DeviceDetailState>(
      'emits DeviceDetailLoaded with telemetry when initialization completes',
      build: () => DeviceDetailCubit(
        deviceId: 'HG-000001',
        deviceRepository: repo,
        connectionManager: connectionManager,
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<DeviceDetailLoaded>().having(
          (s) => s.device.id,
          'device.id',
          'HG-000001',
        ),
      ],
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<DeviceDetailLoaded>());
        if (state is DeviceDetailLoaded) {
          expect(state.device.name, 'Living Room');
          expect(state.telemetry.timer.status, DeviceTimerStatus.running);
        }
      },
    );

    blocTest<DeviceDetailCubit, DeviceDetailState>(
      'emits DeviceDetailError when device ID is not found',
      build: () => DeviceDetailCubit(
        deviceId: 'UNKNOWN_ID',
        deviceRepository: repo,
        connectionManager: connectionManager,
      ),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<DeviceDetailError>().having(
          (s) => s.message,
          'message',
          contains('not found'),
        ),
      ],
    );

    blocTest<DeviceDetailCubit, DeviceDetailState>(
      'sends StartTimerCommand and receives execution result',
      build: () => DeviceDetailCubit(
        deviceId: 'HG-000001',
        deviceRepository: repo,
        connectionManager: connectionManager,
      ),
      wait: const Duration(milliseconds: 400),
      act: (cubit) async {
        await Future<void>.delayed(Duration.zero);
        await cubit.sendCommand(const StartTimerCommand());
      },
      expect: () => [
        isA<DeviceDetailLoaded>(),
        isA<DeviceDetailLoaded>().having(
          (s) => s.pendingCommand,
          'pendingCommand',
          'start',
        ),
        isA<DeviceDetailLoaded>().having(
          (s) => s.lastCommandResult?.succeeded,
          'lastCommandResult.succeeded',
          isTrue,
        ),
      ],
      verify: (cubit) {
        final state = cubit.state;
        expect(state, isA<DeviceDetailLoaded>());
        if (state is DeviceDetailLoaded) {
          expect(state.lastCommandResult?.succeeded, isTrue);
          expect(state.pendingCommand, isNull);
        }
      },
    );
  });
}
