import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/features/groups/domain/entities/group_models.dart';

void main() {
  group('DeviceGroup', () {
    test('deviceCount reflects the device list length', () {
      final group = DeviceGroup(
        id: 'grp-001',
        ownerId: 'user-1',
        name: 'Home',
        deviceIds: ['HG-000001', 'HG-000002', 'HG-000003'],
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

      expect(group.deviceCount, 3);
    });
  });

  group('GroupCommandResult', () {
    test('successCount / failedCount / offlineCount compute correctly', () {
      final result = GroupCommandResult(
        groupId: 'grp-001',
        commandType: 'start',
        deviceResults: const [
          GroupDeviceResult(
            deviceId: 'd1',
            deviceName: 'D1',
            status: GroupCommandStatus.successful,
          ),
          GroupDeviceResult(
            deviceId: 'd2',
            deviceName: 'D2',
            status: GroupCommandStatus.offline,
          ),
          GroupDeviceResult(
            deviceId: 'd3',
            deviceName: 'D3',
            status: GroupCommandStatus.failed,
            errorMessage: 'Timeout',
          ),
        ],
        startedAt: DateTime(2026),
        completedAt: DateTime(2026),
      );

      expect(result.totalCount, 3);
      expect(result.successCount, 1);
      expect(result.offlineCount, 1);
      expect(result.failedCount, 1);
      expect(result.isFullSuccess, isFalse);
      expect(result.hasAnyFailure, isTrue);
    });

    test('isFullSuccess is true when every device succeeded', () {
      final result = GroupCommandResult(
        groupId: 'grp-001',
        commandType: 'pause',
        deviceResults: const [
          GroupDeviceResult(
            deviceId: 'd1',
            deviceName: 'D1',
            status: GroupCommandStatus.successful,
          ),
          GroupDeviceResult(
            deviceId: 'd2',
            deviceName: 'D2',
            status: GroupCommandStatus.successful,
          ),
        ],
        startedAt: DateTime(2026),
        completedAt: DateTime(2026),
      );

      expect(result.isFullSuccess, isTrue);
      expect(result.hasAnyFailure, isFalse);
    });
  });
}
