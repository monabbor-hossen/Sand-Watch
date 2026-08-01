import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/features/device_control/data/device_command_serializer.dart';
import 'package:smart_hourglass/features/device_control/domain/entities/device_command.dart';

void main() {
  test('serializes a timer command in a transport-neutral envelope', () {
    final timestamp = DateTime.utc(2026, 7, 24, 10, 30);
    final envelope = DeviceCommandEnvelope(
      protocolVersion: 1,
      commandId: 'command-1',
      deviceId: 'HG-000001',
      command: const SetTimerCommand(duration: Duration(minutes: 5)),
      timestamp: timestamp,
    );

    expect(DeviceCommandSerializer.toJson(envelope), {
      'protocolVersion': 1,
      'commandId': 'command-1',
      'deviceId': 'HG-000001',
      'type': 'set_timer',
      'timestamp': '2026-07-24T10:30:00.000Z',
      'payload': {'durationSeconds': 300},
    });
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
}
