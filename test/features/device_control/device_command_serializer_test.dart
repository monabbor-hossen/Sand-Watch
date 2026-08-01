import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/features/device_control/data/device_command_serializer.dart';
import 'package:smart_hourglass/features/device_control/domain/entities/device_command.dart';

void main() {
  group('DeviceCommandSerializer', () {
    test('serializes a SetTimerCommand envelope with all payload fields', () {
      final timestamp = DateTime.utc(2026, 7, 24, 10, 30);
      final envelope = DeviceCommandEnvelope(
        protocolVersion: 1,
        commandId: 'command-1',
        deviceId: 'HG-000001',
        command: const SetTimerCommand(
          duration: Duration(minutes: 5),
          autoStart: false,
        ),
        timestamp: timestamp,
      );

      expect(DeviceCommandSerializer.toJson(envelope), {
        'protocolVersion': 1,
        'commandId': 'command-1',
        'deviceId': 'HG-000001',
        'type': 'set_timer',
        'timestamp': '2026-07-24T10:30:00.000Z',
        'payload': {'durationSeconds': 300, 'autoStart': false},
      });
    });

    test('serializes a SetBrightnessCommand with correct payload', () {
      final timestamp = DateTime.utc(2026, 7, 24, 10, 31);
      final envelope = DeviceCommandEnvelope(
        protocolVersion: 1,
        commandId: 'command-2',
        deviceId: 'HG-000002',
        command: const SetBrightnessCommand(brightness: 180),
        timestamp: timestamp,
      );

      final json = DeviceCommandSerializer.toJson(envelope);
      expect(json['type'], 'set_brightness');
      expect((json['payload'] as Map)['brightness'], 180);
    });

    test('serializes a StartTimerCommand with empty payload', () {
      final envelope = DeviceCommandEnvelope(
        protocolVersion: 1,
        commandId: 'command-3',
        deviceId: 'HG-000001',
        command: const StartTimerCommand(),
        timestamp: DateTime.utc(2026),
      );

      final json = DeviceCommandSerializer.toJson(envelope);
      expect(json['type'], 'start');
      expect(json['payload'], isEmpty);
    });

    test('maps an accepted acknowledgement', () {
      final result = DeviceCommandSerializer.acknowledgementFromJson({
        'protocolVersion': 1,
        'commandId': 'command-1',
        'deviceId': 'HG-000001',
        'status': 'accepted',
        'errorCode': null,
        'timestamp': '2026-07-24T10:30:01.000Z',
      });

      expect(result.status, CommandStatus.accepted);
      expect(result.errorCode, isNull);
    });

    test('maps a cancelled acknowledgement', () {
      final result = DeviceCommandSerializer.acknowledgementFromJson({
        'protocolVersion': 1,
        'commandId': 'command-4',
        'deviceId': 'HG-000001',
        'status': 'cancelled',
        'errorCode': null,
        'timestamp': '2026-07-24T10:30:02.000Z',
      });

      expect(result.status, CommandStatus.cancelled);
    });

    test('maps a timed_out acknowledgement with error code', () {
      final result = DeviceCommandSerializer.acknowledgementFromJson({
        'protocolVersion': 1,
        'commandId': 'command-5',
        'deviceId': 'HG-000003',
        'status': 'timed_out',
        'errorCode': 'TIMEOUT_001',
        'timestamp': '2026-07-24T10:30:03.000Z',
      });

      expect(result.status, CommandStatus.timedOut);
      expect(result.errorCode, 'TIMEOUT_001');
    });

    test('throws FormatException for an unknown status string', () {
      expect(
        () => DeviceCommandSerializer.acknowledgementFromJson({
          'protocolVersion': 1,
          'commandId': 'x',
          'deviceId': 'HG-000001',
          'status': 'exploded',
          'errorCode': null,
          'timestamp': '2026-07-24T10:30:00.000Z',
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
