# Smart Hourglass

Commercial Flutter foundation for the ESP32 Smart Hourglass companion app.
This repository currently contains **Phase 1 only**: application bootstrap,
configuration, design tokens, navigation, domain boundaries, development fakes,
and foundation tests.

## Requirements

- Flutter 3.44.4 or a compatible stable release
- Dart 3.12.2 or a compatible version
- Android Studio/Xcode platform tooling for the target device

## Run

The normal Phase 1 shell does not initialize a backend:

```sh
flutter run
```

Enable realistic in-memory development adapters explicitly:

```sh
flutter run --dart-define=DEMO_MODE=true
```

Demo mode is rejected when `APP_ENV=production`.

## Configuration

Values are supplied with `--dart-define` or `--dart-define-from-file`. Do not
commit secrets or device credentials.

| Define | Default | Purpose |
| --- | --- | --- |
| `APP_ENV` | `development` | `development`, `staging`, or `production` |
| `BACKEND_TYPE` | `firebase` | Repository composition: `firebase` or `vps` |
| `DEMO_MODE` | `false` | In-memory development services |
| `FIREBASE_EMULATORS` | `false` | Future emulator wiring |
| `API_BASE_URL` | empty | Required for the future VPS backend |
| `MQTT_HOST` | empty | Future broker hostname |
| `MQTT_TLS_PORT` | `8883` | Future TLS listener |
| `MQTT_WS_URL` | empty | Future WebSocket listener |
| `FEATURE_MQTT` | `false` | Future MQTT adapter flag |

The hotspot URL and protocol limits live in
`DeviceProtocolConfig`. BLE UUID strings are deliberately blank until the ESP32
firmware contract is finalized.

## Architecture

The project is feature-first. UI depends on Riverpod providers and domain
contracts; it does not know whether Firebase, BLE, hotspot, or a future VPS
fulfills them.

```text
presentation -> providers/use cases -> repository + transport contracts
                                      -> Firebase/fake/API adapters
```

`DeviceConnectionManager` is the sole connection facade exposed to application
features. Its production implementation will select cloud, BLE, hotspot, then
offline cache; track each device independently; deduplicate commands; wait for
device acknowledgements; and reconnect with bounded backoff. The Phase 1 fake
models these boundaries but is not evidence of hardware communication.

Domain commands are serialized by a separate mapper, keeping Firebase and MQTT
payloads out of domain entities. Backend selection occurs in providers, never
widgets.

## Package choices

- `flutter_riverpod`: dependency injection and correctly scoped state
- `go_router`: guarded/deep-link-ready navigation and nested shell
- `uuid`: auditable, idempotent command identifiers
- `intl`: future locale-aware display
- `collection`: immutable/collection utilities for later state merging
- `google_fonts`: centralized, replaceable Manrope typography

Only packages needed by Phase 1 are installed. Firebase, BLE, MQTT, storage,
audio, and file dependencies are deferred until their corresponding phase so
their actual APIs can be verified when implemented.

## Firebase and hardware TODOs

No Firebase project or ESP32 hardware configuration is required for Phase 1.
Phase 2 requires the product owner to create/select Firebase projects, register
Android/iOS apps, supply generated platform configuration files, choose
Authentication providers, and decide emulator/project identifiers.

Later hardware phases require firmware-agreed BLE UUIDs, hotspot endpoints,
provisioning security, acknowledgement semantics, alarm integrity checks, and
physical-device testing. Never place Wi-Fi passwords, Firebase admin keys, or
permanent MQTT administrative credentials in this app.

## Quality checks

```sh
dart format .
flutter analyze
flutter test
```

## Roadmap boundary

The next recommended step is Phase 2: Firebase initialization hooks,
authentication repository/adapters, sign-in and registration flows, email
verification, password recovery, router guards, and fake-auth fallback.
