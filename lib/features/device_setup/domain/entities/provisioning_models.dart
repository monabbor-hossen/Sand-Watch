import 'package:equatable/equatable.dart';

enum ProvisioningStep {
  discovering,
  connectingLocally,
  configuringWifi,
  verifyingCloud,
  claimingOwnership,
  completed,
  failed,
}

class ProvisioningSession extends Equatable {
  const ProvisioningSession({
    required this.id,
    required this.step,
    this.scannedDeviceId,
    this.scannedDeviceName,
    this.wifiSsid,
    this.errorMessage,
  });

  final String id;
  final ProvisioningStep step;
  
  /// The temporary ID or MAC address of the device during BLE/Hotspot connection
  final String? scannedDeviceId;
  final String? scannedDeviceName;
  
  /// The Wi-Fi network the device is being told to join
  final String? wifiSsid;
  
  final String? errorMessage;

  ProvisioningSession copyWith({
    ProvisioningStep? step,
    String? scannedDeviceId,
    String? scannedDeviceName,
    String? wifiSsid,
    String? errorMessage,
  }) {
    return ProvisioningSession(
      id: id,
      step: step ?? this.step,
      scannedDeviceId: scannedDeviceId ?? this.scannedDeviceId,
      scannedDeviceName: scannedDeviceName ?? this.scannedDeviceName,
      wifiSsid: wifiSsid ?? this.wifiSsid,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        id,
        step,
        scannedDeviceId,
        scannedDeviceName,
        wifiSsid,
        errorMessage,
      ];
}
