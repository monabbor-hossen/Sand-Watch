class DeviceProtocolConfig {
  const DeviceProtocolConfig({
    this.protocolVersion = 1,
    this.maximumTimerDuration = const Duration(hours: 24),
    this.maximumAlarmDuration = const Duration(seconds: 30),
    this.maximumAlarmBytes = 150 * 1024,
    this.hotspotBaseUrl = 'http://192.168.4.1',
    this.bleServiceUuid = '',
    this.bleCommandCharacteristicUuid = '',
    this.bleStateCharacteristicUuid = '',
    this.bleProvisioningCharacteristicUuid = '',
  });

  final int protocolVersion;
  final Duration maximumTimerDuration;
  final Duration maximumAlarmDuration;
  final int maximumAlarmBytes;
  final String hotspotBaseUrl;

  // TODO(hardware): Set UUIDs shared with the production ESP32 firmware.
  final String bleServiceUuid;
  final String bleCommandCharacteristicUuid;
  final String bleStateCharacteristicUuid;
  final String bleProvisioningCharacteristicUuid;
}
