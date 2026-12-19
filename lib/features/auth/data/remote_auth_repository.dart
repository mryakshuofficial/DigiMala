import '../../../core/backend/api_error.dart';
import '../../../core/backend/repository_contracts.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._backend);

  final BackendAuthRepository _backend;

  @override
  AuthSession currentSession() => const AuthSession.unauthenticated();

  @override
  Future<AuthSession> register(RegistrationDraft draft) =>
      _backend.register(draft);

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) => _backend.loginWithEmail(
    AuthCredentials(identifier: email, secret: password),
  );

  @override
  Future<AuthSession> signInWithMobile({
    required String countryCode,
    required String mobile,
    required String password,
  }) => _backend.loginWithMobile(
    AuthCredentials(identifier: '$countryCode$mobile', secret: password),
  );

  @override
  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  }) => _backend.sendOtp(type: type, identifier: identifier);

  @override
  Future<void> verifyOtp(String code) async {
    await _backend.verifyOtp(code);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _backend.forgotPassword(email);

  @override
  Future<void> updatePassword(String password) {
    throw const ApiException(ApiErrorCode.validationError);
  }

  @override
  Future<AuthSession> continueAsGuest() async => const AuthSession.guest();

  @override
  Future<void> signOut() => _backend.logout();
}
