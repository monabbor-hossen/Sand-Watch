import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/core/config/app_environment.dart';

void main() {
  test('rejects demo mode in production', () {
    const environment = AppEnvironment(
      name: EnvironmentName.production,
      backendType: BackendType.firebase,
      demoMode: true,
      useFirebaseEmulators: false,
      apiBaseUrl: '',
      mqttHost: '',
      mqttTlsPort: 8883,
      mqttWebSocketUrl: '',
      featureFlags: {},
    );

    expect(environment.validate, throwsStateError);
  });

  test('requires an API base URL for VPS mode', () {
    const environment = AppEnvironment(
      name: EnvironmentName.staging,
      backendType: BackendType.vps,
      demoMode: false,
      useFirebaseEmulators: false,
      apiBaseUrl: '',
      mqttHost: '',
      mqttTlsPort: 8883,
      mqttWebSocketUrl: '',
      featureFlags: {},
    );

    expect(environment.validate, throwsStateError);
  });
}
