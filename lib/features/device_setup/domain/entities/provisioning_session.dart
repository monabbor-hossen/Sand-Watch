/// Domain models for the device setup / provisioning flow.
library;

// ── Provisioning step ─────────────────────────────────────────────────────────

enum ProvisioningStep {
  /// Scanning for nearby BLE devices.
  bleScan,

  /// Connecting to the selected BLE device.
  bleConnect,

  /// Reading device identity from BLE (serial number, claim code, model).
  deviceVerification,

  /// Transmitting Wi-Fi credentials to the device over BLE.
  wifiProvisioning,

  /// Waiting for the device to join home Wi-Fi and reach the cloud.
  cloudActivation,

  /// Assigning a name and room to the device.
  namingAndRoom,

  /// Setup completed successfully.
  completed,

  /// Setup failed at some step — may be resumed.
  failed,
}

// ── Provisioning status ───────────────────────────────────────────────────────

enum ProvisioningStatus {
  notStarted,
  inProgress,
  waitingForUser,
  completed,
  failed,
  resumable,
}

// ── Provisioning session ──────────────────────────────────────────────────────

/// Represents an in-progress or resumable device setup session.
///
/// Saved locally so users can resume interrupted setup flows.
class ProvisioningSession {
  const ProvisioningSession({
    required this.sessionId,
    required this.userId,
    required this.currentStep,
    required this.status,
    required this.startedAt,
    required this.updatedAt,
    this.discoveredDeviceId,
    this.discoveredSerialNumber,
    this.discoveredModel,
    this.discoveredFirmwareVersion,
    this.discoveredHardwareRevision,
    this.claimCode,
    this.wifiSsid,
    this.assignedName,
    this.assignedRoom,
    this.errorMessage,
    this.completedAt,
  });

  final String sessionId;
  final String userId;
  final ProvisioningStep currentStep;
  final ProvisioningStatus status;
  final DateTime startedAt;
  final DateTime updatedAt;

  // ── Discovered from BLE ──────────────────────────────────────────────
  final String? discoveredDeviceId;
  final String? discoveredSerialNumber;
  final String? discoveredModel;
  final String? discoveredFirmwareVersion;
  final String? discoveredHardwareRevision;

  /// Claim code read from the device or entered manually by the user.
  /// Never stored on Firebase directly — used only locally during pairing.
  final String? claimCode;

  // ── Wi-Fi provisioning ────────────────────────────────────────────────
  final String? wifiSsid;

  // ── Naming ────────────────────────────────────────────────────────────
  final String? assignedName;
  final String? assignedRoom;

  // ── Outcome ───────────────────────────────────────────────────────────
  final String? errorMessage;
  final DateTime? completedAt;

  bool get canResume => status == ProvisioningStatus.resumable;
  bool get isCompleted => status == ProvisioningStatus.completed;
}
