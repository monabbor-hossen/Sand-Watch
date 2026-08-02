import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../../device_control/domain/entities/device_command.dart';
import '../../domain/entities/device_models.dart';
import '../../domain/repositories/device_repository.dart';

/// Persistent production implementation of [DeviceRepository] using SharedPreferences.
///
/// Persists claimed devices per user and simulates live hardware sensor telemetry.
class PersistentDeviceRepository implements DeviceRepository {
  PersistentDeviceRepository() {
    _loadDevices();
  }

  static const _devicesStorageKey = 'persistent_claimed_devices_db';
  final _uuid = const Uuid();

  final Map<String, List<HourglassDevice>> _userDevices = {};
  final Map<String, StreamController<List<HourglassDevice>>> _userControllers = {};
  final Map<String, DeviceTimerState> _timerStates = {};

  Future<void> _loadDevices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_devicesStorageKey);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        decoded.forEach((userId, listJson) {
          final items = (listJson as List<dynamic>)
              .map((e) => _deviceFromJson(e as Map<String, dynamic>))
              .toList();
          _userDevices[userId] = items;
        });
      }

      // Clean up legacy default user devices if present
      if (_userDevices.containsKey('usr_default_001')) {
        _userDevices.remove('usr_default_001');
        await _saveDevices();
      }
    } catch (_) {
    } finally {
      _userDevices.forEach((userId, list) {
        _userControllers[userId]?.add(List.unmodifiable(list));
      });
    }
  }

  Future<void> _saveDevices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _userDevices.map(
        (userId, list) => MapEntry(userId, list.map(_deviceToJson).toList()),
      );
      await prefs.setString(_devicesStorageKey, jsonEncode(map));
    } catch (_) {}
  }

  @override
  Stream<List<HourglassDevice>> watchDevices(String userId) async* {
    final controller = _userControllers.putIfAbsent(
      userId,
      () => StreamController<List<HourglassDevice>>.broadcast(),
    );
    final current = _userDevices[userId] ?? [];
    yield List.unmodifiable(current);
    yield* controller.stream;
  }

  @override
  Stream<DeviceTelemetry> watchTelemetry(String deviceId) {
    var tick = 0;
    Timer? timer;

    late StreamController<DeviceTelemetry> controller;
    controller = StreamController<DeviceTelemetry>(
      onListen: () {
        controller.add(_buildTelemetry(deviceId, tick));
        timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!controller.isClosed) {
            tick++;
            _updateTimerState(deviceId);
            controller.add(_buildTelemetry(deviceId, tick));
          }
        });
      },
      onCancel: () {
        timer?.cancel();
        controller.close();
      },
    );

    return controller.stream;
  }

  void _updateTimerState(String deviceId) {
    final state = _timerStates[deviceId];
    if (state != null && state.status == DeviceTimerStatus.running) {
      if (state.remaining.inSeconds > 0) {
        _timerStates[deviceId] = state.copyWith(
          remaining: state.remaining - const Duration(seconds: 1),
        );
      } else {
        _timerStates[deviceId] = state.copyWith(
          status: DeviceTimerStatus.completed,
          remaining: Duration.zero,
        );
      }
    }
  }

  DeviceTelemetry _buildTelemetry(String deviceId, int t) {
    final timerState = _timerStates.putIfAbsent(
      deviceId,
      () => DeviceTimerState(
        status: DeviceTimerStatus.idle,
        configuredDuration: const Duration(minutes: 10),
        remaining: const Duration(minutes: 10),
        expectedCompletionAt: null,
      ),
    );

    return DeviceTelemetry(
      deviceId: deviceId,
      temperatureCelsius: 23.4 + ((t % 5) * 0.1),
      humidityPercent: 48.0 + (t % 3),
      orientation: 'Upright',
      signalStrength: -52 - (t % 4),
      timer: timerState,
      measuredAt: DateTime.now(),
      isCached: false,
    );
  }

  @override
  Future<Result<HourglassDevice>> getDevice(String deviceId) async {
    for (final list in _userDevices.values) {
      final match = list.where((d) => d.id == deviceId).firstOrNull;
      if (match != null) return Success(match);
    }
    return Error(
      Failure(
        kind: FailureKind.notFound,
        message: 'Device $deviceId was not found.',
      ),
    );
  }

  @override
  Future<Result<void>> refresh(String userId) async {
    _notifyUser(userId);
    return const Success(null);
  }

  @override
  Future<Result<HourglassDevice>> addDevice({
    required String userId,
    required String claimCode,
    required String name,
    String? roomName,
  }) async {
    final code = claimCode.trim().toUpperCase();
    if (code.length < 4) {
      return const Error(
        Failure(
          kind: FailureKind.validation,
          message: 'Invalid claim code. Code must be at least 4 characters.',
        ),
      );
    }

    final newId = 'HG-${_uuid.v4().substring(0, 6).toUpperCase()}';
    final device = HourglassDevice(
      id: newId,
      serialNumber: 'SN-$code',
      ownerId: userId,
      name: name.trim().isEmpty ? 'Hourglass $newId' : name.trim(),
      roomName: roomName?.trim().isEmpty == true ? null : roomName?.trim(),
      model: 'Smart Sand Watch V1',
      hardwareRevision: 'r1.0',
      firmwareVersion: '1.4.2',
      capabilities: const DeviceCapabilities(
        supportsBle: true,
        supportsHotspot: true,
        supportsCloud: true,
        supportsAlarmUpload: true,
        supportsOta: true,
      ),
      lastSeenAt: DateTime.now(),
      preferredTransport: DeviceTransport.cloud,
      isClaimed: true,
      isArchived: false,
    );

    final list = _userDevices.putIfAbsent(userId, () => []);
    list.add(device);
    await _saveDevices();
    _notifyUser(userId);

    return Success(device);
  }

  @override
  Future<Result<void>> removeDevice({
    required String userId,
    required String deviceId,
  }) async {
    final list = _userDevices[userId];
    if (list != null) {
      list.removeWhere((d) => d.id == deviceId);
      await _saveDevices();
      _notifyUser(userId);
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> updateDeviceName({
    required String deviceId,
    required String name,
  }) async {
    for (final entry in _userDevices.entries) {
      final idx = entry.value.indexWhere((d) => d.id == deviceId);
      if (idx != -1) {
        final old = entry.value[idx];
        entry.value[idx] = HourglassDevice(
          id: old.id,
          serialNumber: old.serialNumber,
          ownerId: old.ownerId,
          name: name.trim(),
          roomName: old.roomName,
          model: old.model,
          hardwareRevision: old.hardwareRevision,
          firmwareVersion: old.firmwareVersion,
          capabilities: old.capabilities,
          lastSeenAt: old.lastSeenAt,
          preferredTransport: old.preferredTransport,
          isClaimed: old.isClaimed,
          isArchived: old.isArchived,
        );
        await _saveDevices();
        _notifyUser(entry.key);
        return const Success(null);
      }
    }
    return const Error(
      Failure(kind: FailureKind.notFound, message: 'Device not found.'),
    );
  }

  @override
  Future<Result<void>> updateDeviceRoom({
    required String deviceId,
    String? roomName,
  }) async {
    for (final entry in _userDevices.entries) {
      final idx = entry.value.indexWhere((d) => d.id == deviceId);
      if (idx != -1) {
        final old = entry.value[idx];
        entry.value[idx] = HourglassDevice(
          id: old.id,
          serialNumber: old.serialNumber,
          ownerId: old.ownerId,
          name: old.name,
          roomName: roomName?.trim().isEmpty == true ? null : roomName?.trim(),
          model: old.model,
          hardwareRevision: old.hardwareRevision,
          firmwareVersion: old.firmwareVersion,
          capabilities: old.capabilities,
          lastSeenAt: old.lastSeenAt,
          preferredTransport: old.preferredTransport,
          isClaimed: old.isClaimed,
          isArchived: old.isArchived,
        );
        await _saveDevices();
        _notifyUser(entry.key);
        return const Success(null);
      }
    }
    return const Error(
      Failure(kind: FailureKind.notFound, message: 'Device not found.'),
    );
  }

  void _notifyUser(String userId) {
    final list = _userDevices[userId] ?? [];
    _userControllers[userId]?.add(List.unmodifiable(list));
  }

  Map<String, dynamic> _deviceToJson(HourglassDevice d) => {
        'id': d.id,
        'serialNumber': d.serialNumber,
        'ownerId': d.ownerId,
        'name': d.name,
        'roomName': d.roomName,
        'model': d.model,
        'hardwareRevision': d.hardwareRevision,
        'firmwareVersion': d.firmwareVersion,
        'lastSeenAt': d.lastSeenAt?.toIso8601String(),
        'preferredTransport': d.preferredTransport.name,
        'isClaimed': d.isClaimed,
        'isArchived': d.isArchived,
      };

  HourglassDevice _deviceFromJson(Map<String, dynamic> json) => HourglassDevice(
        id: json['id'] as String,
        serialNumber: json['serialNumber'] as String,
        ownerId: json['ownerId'] as String,
        name: json['name'] as String,
        roomName: json['roomName'] as String?,
        model: json['model'] as String,
        hardwareRevision: json['hardwareRevision'] as String,
        firmwareVersion: json['firmwareVersion'] as String,
        capabilities: const DeviceCapabilities(
          supportsBle: true,
          supportsHotspot: true,
          supportsCloud: true,
          supportsAlarmUpload: true,
          supportsOta: true,
        ),
        lastSeenAt: json['lastSeenAt'] != null
            ? DateTime.tryParse(json['lastSeenAt'] as String)
            : null,
        preferredTransport: DeviceTransport.values.byName(
          json['preferredTransport'] as String? ?? 'cloud',
        ),
        isClaimed: json['isClaimed'] as bool? ?? true,
        isArchived: json['isArchived'] as bool? ?? false,
      );

  @override
  void applyCommand(String deviceId, dynamic command) {
    if (command is! DeviceCommand) return;
    
    final currentState = _timerStates[deviceId] ?? DeviceTimerState(
      status: DeviceTimerStatus.idle,
      configuredDuration: const Duration(minutes: 10),
      remaining: const Duration(minutes: 10),
    );

    if (command is StartTimerCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        status: DeviceTimerStatus.running,
        expectedCompletionAt: DateTime.now().add(currentState.remaining),
      );
    } else if (command is PauseTimerCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        status: DeviceTimerStatus.paused,
        expectedCompletionAt: null,
      );
    } else if (command is ResumeTimerCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        status: DeviceTimerStatus.running,
        expectedCompletionAt: DateTime.now().add(currentState.remaining),
      );
    } else if (command is ResetTimerCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        status: DeviceTimerStatus.idle,
        remaining: currentState.configuredDuration,
        expectedCompletionAt: null,
      );
    } else if (command is AddTimeCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        remaining: currentState.remaining + command.additionalDuration,
        expectedCompletionAt: currentState.status == DeviceTimerStatus.running 
            ? DateTime.now().add(currentState.remaining + command.additionalDuration)
            : null,
      );
    } else if (command is SetTimerCommand) {
      _timerStates[deviceId] = currentState.copyWith(
        configuredDuration: command.duration,
        remaining: command.duration,
        status: command.autoStart ? DeviceTimerStatus.running : DeviceTimerStatus.idle,
        expectedCompletionAt: command.autoStart ? DateTime.now().add(command.duration) : null,
      );
    }
  }
}
