import 'auth_models.dart';

abstract class AuthRepository {
  AuthSession currentSession();

  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSession> signInWithMobile({
    required String countryCode,
    required String mobile,
    required String password,
  });

  Future<AuthSession> register(RegistrationDraft draft);

  Future<void> sendPasswordResetEmail(String email);

  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  });

  Future<void> verifyOtp(String code);

  Future<void> updatePassword(String password);

  Future<AuthSession> continueAsGuest();

  Future<void> signOut();
}
