import '../../../features/devices/domain/entities/device_models.dart';

abstract final class ConnectionPriority {
  static const automaticOrder = [
    DeviceTransport.cloud,
    DeviceTransport.bluetooth,
    DeviceTransport.hotspot,
  ];

  static DeviceTransport select(Set<DeviceTransport> available) {
    return automaticOrder.firstWhere(
      available.contains,
      orElse: () => DeviceTransport.none,
    );
  }
}
