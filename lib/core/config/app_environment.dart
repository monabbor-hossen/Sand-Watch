enum EnvironmentName { development, staging, production }

enum BackendType { firebase, vps }

class AppEnvironment {
  const AppEnvironment({
    required this.name,
    required this.backendType,
    required this.demoMode,
    required this.useFirebaseEmulators,
    required this.apiBaseUrl,
    required this.mqttHost,
    required this.mqttTlsPort,
    required this.mqttWebSocketUrl,
    required this.featureFlags,
  });

  factory AppEnvironment.fromDefines() {
    const environmentValue = String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    );
    const backendValue = String.fromEnvironment(
      'BACKEND_TYPE',
      defaultValue: 'firebase',
    );

    return AppEnvironment(
      name: EnvironmentName.values.byName(environmentValue),
      backendType: BackendType.values.byName(backendValue),
      demoMode: const bool.fromEnvironment('DEMO_MODE', defaultValue: false),
      useFirebaseEmulators: const bool.fromEnvironment(
        'FIREBASE_EMULATORS',
        defaultValue: false,
      ),
      apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
      mqttHost: const String.fromEnvironment('MQTT_HOST'),
      mqttTlsPort: const int.fromEnvironment(
        'MQTT_TLS_PORT',
        defaultValue: 8883,
      ),
      mqttWebSocketUrl: const String.fromEnvironment('MQTT_WS_URL'),
      featureFlags: const {
        'mqtt': bool.fromEnvironment('FEATURE_MQTT'),
        'appleSignIn': bool.fromEnvironment('FEATURE_APPLE_SIGN_IN'),
      },
    );
  }

  final EnvironmentName name;
  final BackendType backendType;
  final bool demoMode;
  final bool useFirebaseEmulators;
  final String apiBaseUrl;
  final String mqttHost;
  final int mqttTlsPort;
  final String mqttWebSocketUrl;
  final Map<String, bool> featureFlags;

  bool get isProduction => name == EnvironmentName.production;

  void validate() {
    if (isProduction && demoMode) {
      throw StateError('Demo mode cannot be enabled in production.');
    }
    if (backendType == BackendType.vps && apiBaseUrl.isEmpty) {
      throw StateError('API_BASE_URL is required for the VPS backend.');
    }
    if (isProduction && featureFlags['mqtt'] == true && mqttHost.isEmpty) {
      throw StateError('MQTT_HOST is required when MQTT is enabled.');
    }
  }
}
