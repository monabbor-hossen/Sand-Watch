import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../authentication/domain/entities/app_user.dart';
import '../../../authentication/domain/repositories/auth_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Waiting for the first emission from [AuthRepository.watchCurrentUser].
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// A user is signed in.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

/// No signed-in user.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Authentication stream emitted an error.
final class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

/// Streams the current authentication state from [AuthRepository].
///
/// Provided at the root [MultiBlocProvider] so the entire widget tree can
/// access the signed-in user without re-fetching.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._authRepository) : super(const AuthInitial()) {
    _subscription = _authRepository.watchCurrentUser().listen(
      (user) {
        if (user == null) {
          emit(const AuthUnauthenticated());
        } else {
          emit(AuthAuthenticated(user));
        }
      },
      onError: (Object error) {
        emit(AuthError(error.toString()));
      },
    );
  }

  final AuthRepository _authRepository;
  late final StreamSubscription<AppUser?> _subscription;

  /// The current [AppUser] if authenticated, otherwise null.
  AppUser? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
