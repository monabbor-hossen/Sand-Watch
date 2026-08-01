import '../../../../core/result/result.dart';
import '../entities/app_user.dart';

/// Contract for all authentication operations.
///
/// Implementations: [FakeAuthRepository] (demo), [FirebaseAuthRepository] (Phase 2).
abstract interface class AuthRepository {
  /// A stream that emits the current user on auth-state changes.
  /// Emits null when no user is signed in.
  Stream<AppUser?> watchCurrentUser();

  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<AppUser>> register({
    required String email,
    required String password,
    required String displayName,
  });

  Future<Result<void>> signOut();

  Future<Result<void>> sendPasswordReset({required String email});

  Future<Result<void>> sendEmailVerification();

  /// Permanently deletes the current user's account and all owned data.
  Future<Result<void>> deleteAccount({required String password});
}
