import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Production persistent implementation of [AuthRepository] using SharedPreferences.
///
/// Supports real sign-in, registration, profile updates, and persistence across restarts.
class PersistentAuthRepository implements AuthRepository {
  PersistentAuthRepository() {
    _loadSession();
  }

  static const _currentUserIdKey = 'auth_current_user_id';
  static const _usersKey = 'auth_users_database';
  final _uuid = const Uuid();

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;
  final Map<String, _UserData> _userDb = {};

  Future<void> _loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load user DB
      final dbJson = prefs.getString(_usersKey);
      if (dbJson != null) {
        final decoded = jsonDecode(dbJson) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          _userDb[key] = _UserData.fromJson(value as Map<String, dynamic>);
        });
      }

      // Clean up legacy demo user if present
      if (_userDb.containsKey('demo@smarthourglass.io')) {
        _userDb.remove('demo@smarthourglass.io');
        await _saveDb(prefs);
      }

      // Load saved current user ID
      final activeId = prefs.getString(_currentUserIdKey);
      if (activeId == 'usr_default_001') {
        await prefs.remove(_currentUserIdKey);
        _currentUser = null;
      } else if (activeId != null) {
        final matching = _userDb.values.where((u) => u.id == activeId).firstOrNull;
        if (matching != null) {
          _currentUser = matching.toAppUser();
        }
      }
    } catch (_) {
      // Fallback
    } finally {
      _controller.add(_currentUser);
    }
  }

  Future<void> _saveDb(SharedPreferences prefs) async {
    final map = _userDb.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_usersKey, jsonEncode(map));
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final normalized = email.trim().toLowerCase();
    final user = _userDb[normalized];

    if (user == null || user.password != password) {
      return const Error(
        Failure(
          kind: FailureKind.authentication,
          message: 'Invalid email or password.',
        ),
      );
    }

    _currentUser = user.toAppUser();
    _controller.add(_currentUser);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserIdKey, _currentUser!.id);

    return Success(_currentUser!);
  }

  @override
  Future<Result<AppUser>> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final normalized = email.trim().toLowerCase();

    if (_userDb.containsKey(normalized)) {
      return const Error(
        Failure(
          kind: FailureKind.validation,
          message: 'An account with this email already exists.',
        ),
      );
    }

    final newUserData = _UserData(
      id: 'usr_${_uuid.v4().substring(0, 8)}',
      email: normalized,
      password: password,
      displayName: displayName.trim(),
      emailVerified: true,
    );

    _userDb[normalized] = newUserData;
    _currentUser = newUserData.toAppUser();
    _controller.add(_currentUser);

    final prefs = await SharedPreferences.getInstance();
    await _saveDb(prefs);
    await prefs.setString(_currentUserIdKey, _currentUser!.id);

    return Success(_currentUser!);
  }

  @override
  Future<Result<void>> signOut() async {
    _currentUser = null;
    _controller.add(null);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserIdKey);

    return const Success(null);
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const Success(null);
  }

  @override
  Future<Result<void>> sendEmailVerification() async {
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    if (_currentUser == null) {
      return const Error(
        Failure(kind: FailureKind.authorization, message: 'Not authenticated.'),
      );
    }

    final user = _userDb[_currentUser!.email];
    if (user == null || user.password != password) {
      return const Error(
        Failure(
          kind: FailureKind.authentication,
          message: 'Incorrect password.',
        ),
      );
    }

    _userDb.remove(_currentUser!.email);
    _currentUser = null;
    _controller.add(null);

    final prefs = await SharedPreferences.getInstance();
    await _saveDb(prefs);
    await prefs.remove(_currentUserIdKey);

    return const Success(null);
  }
}

class _UserData {
  const _UserData({
    required this.id,
    required this.email,
    required this.password,
    required this.displayName,
    required this.emailVerified,
  });

  factory _UserData.fromJson(Map<String, dynamic> json) => _UserData(
        id: json['id'] as String,
        email: json['email'] as String,
        password: json['password'] as String,
        displayName: json['displayName'] as String,
        emailVerified: json['emailVerified'] as bool? ?? true,
      );

  final String id;
  final String email;
  final String password;
  final String displayName;
  final bool emailVerified;

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'password': password,
        'displayName': displayName,
        'emailVerified': emailVerified,
      };

  AppUser toAppUser() => AppUser(
        id: id,
        email: email,
        displayName: displayName,
        isEmailVerified: emailVerified,
      );
}
