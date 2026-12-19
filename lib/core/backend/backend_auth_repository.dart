import '../../features/auth/domain/auth_models.dart';
import 'api_client.dart';
import 'backend_session_store.dart';
import 'repository_contracts.dart';

class HttpBackendAuthRepository implements BackendAuthRepository {
  HttpBackendAuthRepository(this._api, this._store);

  final ApiClient _api;
  final BackendSessionStore _store;

  @override
  Future<AuthSession> register(RegistrationDraft draft) async {
    final response = await _api.post(
      '/auth/register',
      body: {
        'fullName': draft.fullName,
        'email': draft.email.trim().isEmpty ? null : draft.email.trim(),
        'mobile': draft.normalizedMobile,
        'preferredLanguage': draft.preferredLanguage,
        'password': draft.password,
      },
    );
    await _saveTokens(response.data);
    return authSessionFromRemotePayload(response.data);
  }

  @override
  Future<AuthSession> loginWithEmail(AuthCredentials credentials) =>
      _login('/auth/login/email', credentials);

  @override
  Future<AuthSession> loginWithMobile(AuthCredentials credentials) =>
      _login('/auth/login/mobile', credentials);

  @override
  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  }) async {
    await _api.post(
      '/auth/otp/send',
      body: {'type': type.name, 'identifier': identifier},
    );
  }

  @override
  Future<AuthSession> verifyOtp(String code) async {
    final response = await _api.post('/auth/otp/verify', body: {'code': code});
    await _saveTokens(response.data);
    return authSessionFromRemotePayload(response.data);
  }

  @override
  Future<void> forgotPassword(String identifier) async {
    await _api.post('/auth/password/forgot', body: {'identifier': identifier});
  }

  @override
  Future<AuthSession> refreshSession() async {
    final refreshToken = await _store.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return const AuthSession.unauthenticated();
    }
    final response = await _api.post(
      '/auth/refresh',
      body: {'refreshToken': refreshToken},
    );
    await _saveTokens(response.data);
    return authSessionFromRemotePayload(response.data);
  }

  @override
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      await _store.clear();
    }
  }

  @override
  Future<AuthUserProfile?> currentUser() async {
    final response = await _api.get('/auth/me');
    if (response.data is! Map) return null;
    return AuthUserProfile.fromJson((response.data as Map).cast());
  }

  @override
  Future<void> deleteAccount() async {
    await _api.delete('/auth/me');
    await _store.clear();
  }

  Future<AuthSession> _login(String path, AuthCredentials credentials) async {
    final response = await _api.post(
      path,
      body: {
        'identifier': credentials.identifier,
        'password': credentials.secret,
      },
    );
    await _saveTokens(response.data);
    return authSessionFromRemotePayload(response.data);
  }

  Future<void> _saveTokens(Object? payload) async {
    if (payload is! Map) return;
    final accessToken = payload['accessToken'] as String?;
    final refreshToken = payload['refreshToken'] as String?;
    if (accessToken == null || refreshToken == null) return;
    await _store.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}

AuthSession authSessionFromRemotePayload(Object? payload) {
  if (payload is! Map) return const AuthSession.unauthenticated();
  final user = payload['user'];
  if (user is! Map) return const AuthSession.unauthenticated();
  return AuthSession.authenticated(
    AuthUserProfile.fromJson(user.cast<String, Object?>()),
  );
}
