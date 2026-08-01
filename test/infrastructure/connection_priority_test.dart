import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/features/devices/domain/entities/device_models.dart';
import 'package:smart_hourglass/infrastructure/transport/connection_manager/connection_priority.dart';

void main() {
  test('selects cloud before local transports', () {
    final selected = ConnectionPriority.select({
      DeviceTransport.hotspot,
      DeviceTransport.bluetooth,
      DeviceTransport.cloud,
    });

    expect(selected, DeviceTransport.cloud);
  });

  test('falls back through bluetooth, hotspot, then offline', () {
    expect(
      ConnectionPriority.select({
        DeviceTransport.hotspot,
        DeviceTransport.bluetooth,
      }),
      DeviceTransport.bluetooth,
    );
    expect(
      ConnectionPriority.select({DeviceTransport.hotspot}),
      DeviceTransport.hotspot,
    );
    expect(ConnectionPriority.select({}), DeviceTransport.none);
  });
}
