import 'package:bloc/bloc.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/provisioning_models.dart';
import '../../../../core/result/result.dart';
import '../../../devices/domain/repositories/device_repository.dart';

class ProvisioningCubit extends Cubit<ProvisioningSession> {
  ProvisioningCubit(this._deviceRepository, this._userId)
      : super(
          ProvisioningSession(
            id: const Uuid().v4(),
            step: ProvisioningStep.discovering,
          ),
        ) {
    _startDiscovery();
  }

  final DeviceRepository _deviceRepository;
  final String _userId;

  Future<void> _startDiscovery() async {
    // In production, this interacts with BleConnectionManager to scan for devices.
    // We mock the discovery delay for UI testing.
    emit(state.copyWith(step: ProvisioningStep.discovering, errorMessage: null));
    await Future<void>.delayed(const Duration(seconds: 3));
    
    emit(state.copyWith(
      step: ProvisioningStep.connectingLocally,
      scannedDeviceId: 'BLE-HG-1234',
      scannedDeviceName: 'Smart Hourglass',
    ));
    
    await Future<void>.delayed(const Duration(seconds: 1));
    emit(state.copyWith(step: ProvisioningStep.configuringWifi));
  }

  void submitWifiCredentials(String ssid, String password) async {
    emit(state.copyWith(
      step: ProvisioningStep.verifyingCloud,
      wifiSsid: ssid,
      errorMessage: null,
    ));

    // Production: send Wi-Fi credentials via BLE/Hotspot to the device.
    // The device then connects to the cloud, and we wait for its status.
    await Future<void>.delayed(const Duration(seconds: 4));
    
    emit(state.copyWith(step: ProvisioningStep.claimingOwnership));
  }

  void claimDevice(String customName, String? roomName) async {
    emit(state.copyWith(errorMessage: null));
    
    // In production, we call our DeviceRepository to register the claim.
    // The claim code would usually be transferred via BLE securely,
    // but for our fake repo, we just simulate a generic claim code.
    final result = await _deviceRepository.addDevice(
      userId: _userId,
      claimCode: 'PROV-1234', // Fake provisioning claim code
      name: customName,
      roomName: roomName,
    );

    switch (result) {
      case Success():
        emit(state.copyWith(step: ProvisioningStep.completed));
      case Error(failure: final f):
        emit(state.copyWith(
          step: ProvisioningStep.claimingOwnership,
          errorMessage: f.message,
        ));
    }
  }

  void retry() {
    if (state.step == ProvisioningStep.failed) {
      _startDiscovery();
    }
  }
}
