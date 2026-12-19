import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._preferences);

  static const _sessionStatusKey = 'digimala.auth.session_status.v1';
  static const _profileKey = 'digimala.auth.profile.v1';
  static const _registeredProfileKey = 'digimala.auth.dev_profile.v1';
  static const _passwordHashKey = 'digimala.auth.dev_password_hash.v1';
  static const _resetIdentifierKey = 'digimala.auth.reset_identifier.v1';
  static const _debugOtp = '123456';

  final SharedPreferences _preferences;

  @override
  AuthSession currentSession() {
    final status = _preferences.getString(_sessionStatusKey);
    if (status == AuthSessionStatus.guest.name) {
      return const AuthSession.guest();
    }
    if (status == AuthSessionStatus.authenticated.name) {
      final profile = _loadProfile(_profileKey);
      if (profile != null) {
        return AuthSession.authenticated(profile);
      }
      _clearSessionOnly();
    }
    return const AuthSession.unauthenticated();
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final profile = _loadProfile(_registeredProfileKey);
    if (profile == null ||
        profile.email?.toLowerCase() != email.toLowerCase()) {
      throw const AuthFailure('invalidCredentials');
    }
    return _signInWithPassword(profile, password);
  }

  @override
  Future<AuthSession> signInWithMobile({
    required String countryCode,
    required String mobile,
    required String password,
  }) async {
    final profile = _loadProfile(_registeredProfileKey);
    if (profile == null || profile.mobile != '$countryCode$mobile') {
      throw const AuthFailure('invalidCredentials');
    }
    return _signInWithPassword(profile, password);
  }

  @override
  Future<AuthSession> register(RegistrationDraft draft) async {
    final profile = AuthUserProfile(
      fullName: draft.fullName.trim(),
      mobile: draft.normalizedMobile,
      email: draft.email.trim().isEmpty ? null : draft.email.trim(),
      preferredLanguage: draft.preferredLanguage,
      platformRole: PlatformRole.user,
    );
    await _preferences.setString(
      _registeredProfileKey,
      jsonEncode(profile.toJson()),
    );
    await _preferences.setString(
      _passwordHashKey,
      _hashPassword(draft.password),
    );
    await _saveSession(AuthSession.authenticated(profile));
    return AuthSession.authenticated(profile);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _preferences.setString(_resetIdentifierKey, email.trim());
  }

  @override
  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  }) async {
    await _preferences.setString(_resetIdentifierKey, identifier.trim());
  }

  @override
  Future<void> verifyOtp(String code) async {
    if (!kDebugMode || code != _debugOtp) {
      throw const AuthFailure('invalidOtp');
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    if ((_preferences.getString(_resetIdentifierKey) ?? '').isEmpty) {
      throw const AuthFailure('resetExpired');
    }
    await _preferences.setString(_passwordHashKey, _hashPassword(password));
    await _preferences.remove(_resetIdentifierKey);
  }

  @override
  Future<AuthSession> continueAsGuest() async {
    const session = AuthSession.guest();
    await _saveSession(session);
    return session;
  }

  @override
  Future<void> signOut() async {
    await _clearSessionOnly();
  }

  Future<AuthSession> _signInWithPassword(
    AuthUserProfile profile,
    String password,
  ) async {
    final storedHash = _preferences.getString(_passwordHashKey);
    if (storedHash == null || storedHash != _hashPassword(password)) {
      throw const AuthFailure('invalidCredentials');
    }
    final session = AuthSession.authenticated(profile);
    await _saveSession(session);
    return session;
  }

  AuthUserProfile? _loadProfile(String key) {
    final raw = _preferences.getString(key);
    if (raw == null) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      return AuthUserProfile.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  Future<void> _saveSession(AuthSession session) async {
    await _preferences.setString(_sessionStatusKey, session.status.name);
    if (session.user != null) {
      await _preferences.setString(
        _profileKey,
        jsonEncode(session.user!.toJson()),
      );
    } else {
      await _preferences.remove(_profileKey);
    }
  }

  Future<void> _clearSessionOnly() async {
    await _preferences.remove(_sessionStatusKey);
    await _preferences.remove(_profileKey);
  }

  String _hashPassword(String password) {
    const salt = 'digimala-local-dev-v1';
    var hash = 2166136261;
    for (final unit in '$salt:$password'.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
