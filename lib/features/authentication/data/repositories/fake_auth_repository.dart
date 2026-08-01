import '../../../../core/result/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Demo-mode authentication — no network calls, no Firebase.
///
/// Pre-signed in as a demo user so the app immediately shows content.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository()
    : _user = const AppUser(
        id: 'demo-user',
        email: 'demo@smarthourglass.local',
        displayName: 'Hourglass Owner',
        isEmailVerified: true,
      );

  AppUser? _user;

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _user;
  }

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    _user = AppUser(
      id: 'demo-user',
      email: email,
      displayName: 'Hourglass Owner',
      isEmailVerified: true,
    );
    return Success(_user!);
  }

  @override
  Future<Result<AppUser>> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _user = AppUser(
      id: 'demo-user',
      email: email,
      displayName: displayName,
      isEmailVerified: false,
    );
    return Success(_user!);
  }

  @override
  Future<Result<void>> signOut() async {
    _user = null;
    return const Success(null);
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    // No-op in demo mode.
    return const Success(null);
  }

  @override
  Future<Result<void>> sendEmailVerification() async {
    // No-op in demo mode.
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    _user = null;
    return const Success(null);
  }
}
