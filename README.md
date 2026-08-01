# Smart Hourglass — Flutter Companion App

Production-ready Flutter application for the Smart Hourglass IoT device. The app controls one or more physical ESP32-based hourglasses over BLE, Wi-Fi hotspot, or cloud (Firebase).

---

## Architecture

```
lib/
├── app/                        # MaterialApp, router, providers, theme
│   ├── router/                 # GoRouter configuration + route names
│   └── theme/                  # AppColors, AppTypography, AppSpacing, AppRadius, AppTheme
├── core/                       # Transport-agnostic infrastructure
│   ├── config/                 # AppEnvironment, DeviceProtocolConfig
│   ├── domain/                 # repository_contracts.dart barrel
│   ├── errors/                 # Failure + FailureKind
│   └── result/                 # Result<T> sealed type (Success / Error)
├── features/                   # Feature-first vertical slices
│   ├── authentication/         # Sign-in/register (Phase 2)
│   ├── alarm/                  # Alarm tune library + OTA upload
│   ├── automation/             # Schedule + trigger-based automations
│   ├── device_control/         # Device command protocol + serialiser
│   ├── device_setup/           # Add-device provisioning wizard (Phase 5)
│   ├── devices/                # Device list, telemetry, per-device providers
│   ├── firmware/               # OTA firmware update management
│   ├── groups/                 # Device group CRUD + group commands
│   ├── home/                   # Home dashboard + app shell
│   ├── notifications/          # In-app notification centre
│   ├── profile/                # User profile + settings
│   └── scenes/                 # Named device configuration presets
└── infrastructure/             # Transport adapters (BLE/Hotspot/Cloud/MQTT)
```

**Key patterns:**
- **State management** — `flutter_riverpod` with `StreamProvider.family` for per-device isolation.  
  _One device's state change never rebuilds another device's widgets._
- **Navigation** — `go_router` with `StatefulShellRoute` for persistent tabs.
- **Repository pattern** — abstract `interface` contracts → swappable fake/Firebase implementations.
- **Result type** — `Result<T>` (`Success<T>` | `Error<T>`) propagates errors without exceptions.
- **Transport abstraction** — `DeviceTransportService` → `DeviceConnectionManager` dispatches commands over BLE, hotspot, or cloud based on device connectivity.

---

## Running the App

### Prerequisites
- Flutter `3.44.4` or later
- Dart `3.8.0` or later

### Demo Mode (Phase 1)

No hardware, no Firebase — runs entirely with in-memory fake repositories.

```bash
flutter run --dart-define=DEMO_MODE=true
```

This starts the app pre-signed in as `demo@smarthourglass.local` with four simulated devices:

| ID | Name | Transport | Timer |
|----|------|-----------|-------|
| HG-000001 | Living Room | Cloud | ▶ Running |
| HG-000002 | Bedroom | Bluetooth | ⏸ Paused |
| HG-000003 | Office | Offline | — |
| HG-000004 | Study | Hotspot | — |

---

## Tests

```bash
flutter test
```

Test files:

| File | What it covers |
|------|---------------|
| `test/app/app_test.dart` | Widget smoke tests — 5-tab shell, navigation |
| `test/core/result/result_test.dart` | `Result<T>` fold + switch exhaustiveness |
| `test/core/config/app_environment_test.dart` | Environment config parsing |
| `test/features/device_control/device_command_serializer_test.dart` | JSON serialisation of all command types + ack parsing |
| `test/features/devices/device_providers_test.dart` | Per-device Riverpod family isolation, telemetry streams |
| `test/features/groups/group_models_test.dart` | `GroupCommandResult` aggregation logic |
| `test/features/timer/timer_validator_test.dart` | Timer duration validation |
| `test/infrastructure/connection_priority_test.dart` | Transport priority resolution |

---

## Design System

All visual tokens live in `lib/app/theme/`:

| Token file | Purpose |
|------------|---------|
| `app_colors.dart` | Dark glassmorphism palette (background, glass, status, transport, semantic) |
| `app_typography.dart` | Manrope font family via `google_fonts` |
| `app_spacing.dart` | 8-point grid (xs=4 … xxxl=64) |
| `app_radius.dart` | Border radii (small=6 … full=100) |
| `app_theme.dart` | Material 3 dark `ThemeData` wiring all tokens into component themes |

### Key colour tokens

| Token | Hex | Use |
|-------|-----|-----|
| `AppColors.primary` | `#F2B84B` | Sand gold — primary actions |
| `AppColors.cyan` | `#39D9F9` | Cloud transport, sensor readings |
| `AppColors.bluetooth` | `#4D7CFE` | BLE transport |
| `AppColors.hotspot` | `#8B6CFF` | Hotspot transport |
| `AppColors.background` | `#070B14` | Page background |
| `AppColors.glassSurface1` | `#0F172A` at 60% | Card surfaces |

---

## Phase Roadmap

| Phase | Scope | Status |
|-------|-------|--------|
| **1 — Foundation** | Theme, models, fake repos, 5-tab UI, router | ✅ Complete |
| 2 — Auth | Firebase Auth, sign-in/register screens | Planned |
| 3 — Real-time Cloud | Firebase RTDB device telemetry | Planned |
| 4 — Device Detail | Control panel, colour picker, timer controls | Planned |
| 5 — Add Device | BLE scan, provisioning wizard | Planned |
| 6 — Alarm Upload | Custom alarm tune library + OTA upload | Planned |
| 7 — Groups & Scenes | Group CRUD, scene presets | Planned |
| 8 — Automation | Trigger/action rules, notifications | Planned |
| 9 — Firmware OTA | ESP32 OTA via Firebase Storage | Planned |
| 10 — Production Transport | Real BLE + hotspot adapters | Planned |

---

## Security Notes

- **One customer never controls another's device.** Every repository operation is scoped to `userId`. The provider layer enforces this — no global device variable.
- **Claim codes** are never persisted to Firebase. They are used locally during provisioning and then discarded.
- **Firmware binaries** are verified by the ESP32 using a SHA-256 checksum before flashing — the Flutter app only initiates the download URL.

---

## VPS Migration Path

All Firebase dependencies are behind repository interfaces. Migrating to a VPS backend requires:

1. Implement `VpsAuthRepository`, `VpsDeviceRepository`, etc.
2. In `providers.dart`, switch `demoMode: false` → evaluate `backendType == BackendType.vps`.
3. No widget or domain code changes required.
