import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/domain/auth_models.dart';
import '../../features/auth/domain/auth_repository.dart';
import 'api_error.dart';
import 'backend_session_store.dart';
import 'supabase_client.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, this._store, this._preferences);

  static const _sessionStatusKey = 'digimala.supabase.session_status.v1';
  static const _profileKey = 'digimala.supabase.profile.v1';
  static const _recoveryEmailKey = 'digimala.supabase.recovery_email.v1';
  static const _pendingSignupEmailKey =
      'digimala.supabase.pending_signup_email.v1';
  static const _pendingSignupMetaKey =
      'digimala.supabase.pending_signup_meta.v1';

  final SupabaseHttpClient _client;
  final BackendSessionStore _store;
  final SharedPreferences _preferences;

  @override
  AuthSession currentSession() {
    final status = _preferences.getString(_sessionStatusKey);
    if (status == AuthSessionStatus.guest.name) {
      return const AuthSession.guest();
    }
    if (status == AuthSessionStatus.authenticated.name) {
      final raw = _preferences.getString(_profileKey);
      if (raw != null) {
        try {
          final decoded = (jsonDecode(raw) as Map).cast<String, Object?>();
          return AuthSession.authenticated(AuthUserProfile.fromJson(decoded));
        } on Object {
          // Ignore corrupted cached profile.
        }
      }
    }
    return const AuthSession.unauthenticated();
  }

  @override
  Future<AuthSession> register(RegistrationDraft draft) async {
    final trimmedEmail = draft.email.trim().toLowerCase();
    if (trimmedEmail.isEmpty) {
      final autoConfirm = await _client.isAutoConfirmEnabled();
      if (autoConfirm == false) {
        throw const AuthFailure('emailRequiredForCloudSignup');
      }
    }
    final authEmail = trimmedEmail.isNotEmpty
        ? trimmedEmail
        : _syntheticEmailForMobile(draft.normalizedMobile);
    try {
      final payload = await _client.signUp(
        email: authEmail,
        password: draft.password,
        metadata: {
          'full_name': draft.fullName.trim(),
          'mobile': draft.normalizedMobile,
          'preferred_language': draft.preferredLanguage,
        },
      );
      final identities = payload.user?['identities'];
      if (identities is List && identities.isEmpty) {
        throw const AuthFailure('userExists');
      }
      if (payload.accessToken == null || payload.refreshToken == null) {
        if (trimmedEmail.isEmpty) {
          throw const AuthFailure('emailRequiredForCloudSignup');
        }
        await _preferences.setString(_pendingSignupEmailKey, trimmedEmail);
        await _preferences.setString(
          _pendingSignupMetaKey,
          jsonEncode({
            'full_name': draft.fullName.trim(),
            'mobile': draft.normalizedMobile,
            'email': trimmedEmail,
            'preferred_language': draft.preferredLanguage,
          }),
        );
        throw const AuthFailure('emailConfirmationRequired');
      }
      await _store.saveTokens(
        accessToken: payload.accessToken!,
        refreshToken: payload.refreshToken!,
      );
      final userId = payload.user?['id'] as String?;
      if (userId == null || userId.isEmpty) {
        throw const AuthFailure('generic');
      }
      await _ensureProfileRow(
        userId: userId,
        fullName: draft.fullName.trim(),
        mobile: draft.normalizedMobile,
        email: trimmedEmail.isEmpty ? null : trimmedEmail,
        preferredLanguage: draft.preferredLanguage,
      );
      final fallbackProfile = AuthUserProfile(
        id: userId,
        fullName: draft.fullName.trim(),
        mobile: draft.normalizedMobile,
        email: trimmedEmail.isEmpty ? null : trimmedEmail,
        preferredLanguage: draft.preferredLanguage,
      );
      final profile = await _loadProfileOrFallback(
        userId: userId,
        fallback: fallbackProfile,
      );
      return _persistAuthenticated(profile);
    } on AuthFailure {
      rethrow;
    } on ApiException catch (error) {
      throw _mapApiError(error, isRegister: true);
    }
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _signInWithResolvedEmail(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  @override
  Future<AuthSession> signInWithMobile({
    required String countryCode,
    required String mobile,
    required String password,
  }) async {
    final fullMobile = '$countryCode${mobile.trim()}';
    var resolvedEmail = _syntheticEmailForMobile(fullMobile);
    try {
      final rpcResult = await _client.rpc(
        'auth_email_for_mobile',
        params: {'p_mobile': fullMobile},
        useUserToken: false,
      );
      if (rpcResult is String && rpcResult.trim().isNotEmpty) {
        resolvedEmail = rpcResult.trim().toLowerCase();
      }
    } on ApiException catch (error) {
      if (error.code == ApiErrorCode.networkUnavailable ||
          error.code == ApiErrorCode.timeout) {
        throw const AuthFailure('networkUnavailable');
      }
      // Fall back to deterministic synthetic mobile email if RPC isn't installed yet.
    }
    return _signInWithResolvedEmail(email: resolvedEmail, password: password);
  }

  Future<AuthSession> _signInWithResolvedEmail({
    required String email,
    required String password,
  }) async {
    try {
      final payload = await _client.signInWithPassword(
        email: email,
        password: password,
      );
      if (payload.accessToken == null || payload.refreshToken == null) {
        throw const AuthFailure('invalidCredentials');
      }
      await _store.saveTokens(
        accessToken: payload.accessToken!,
        refreshToken: payload.refreshToken!,
      );
      final userMap = payload.user ?? await _client.getAuthUser();
      final userId = userMap?['id'] as String?;
      if (userId == null || userId.isEmpty) {
        throw const AuthFailure('invalidCredentials');
      }
      final meta = userMap?['user_metadata'] is Map
          ? (userMap!['user_metadata'] as Map).cast<String, Object?>()
          : const <String, Object?>{};
      final rawEmail = userMap?['email'] as String?;
      final safeEmail =
          rawEmail != null && !rawEmail.endsWith('@digimala.local')
          ? rawEmail
          : null;
      final fallbackProfile = AuthUserProfile(
        id: userId,
        fullName: (meta['full_name'] as String?) ?? 'DigiMala User',
        mobile: (meta['mobile'] as String?) ?? '',
        email: safeEmail,
        preferredLanguage: (meta['preferred_language'] as String?) ?? 'en',
      );
      var profile = await _tryFetchProfileIgnoringDbPermission(userId);
      if (profile == null) {
        await _ensureProfileRow(
          userId: userId,
          fullName: fallbackProfile.fullName,
          mobile: fallbackProfile.mobile,
          email: fallbackProfile.email,
          preferredLanguage: fallbackProfile.preferredLanguage,
        );
        profile = await _loadProfileOrFallback(
          userId: userId,
          fallback: fallbackProfile,
        );
      }
      return _persistAuthenticated(profile);
    } on AuthFailure {
      rethrow;
    } on ApiException catch (error) {
      final failure = _mapApiError(error);
      if (failure.code == 'emailConfirmationRequired' &&
          !email.endsWith('@digimala.local')) {
        await _preferences.setString(_pendingSignupEmailKey, email);
      }
      throw failure;
    }
  }

  Future<AuthSession?> refreshProfile() async {
    if (currentSession().status != AuthSessionStatus.authenticated) return null;
    try {
      final token = await _store.readAccessToken();
      if (token == null || token.isEmpty) return null;
      final authUser = await _client.getAuthUser();
      final userId = authUser?['id'] as String?;
      if (userId == null || userId.isEmpty) return null;
      final profile = await _fetchProfile(userId);
      if (profile == null) return null;
      return _persistAuthenticated(profile);
    } on AuthFailure catch (failure) {
      if (failure.code == 'accountSuspended') {
        await signOut();
        return const AuthSession.unauthenticated();
      }
      return null;
    } on ApiException catch (error) {
      if (_isDbPermissionDenied(error)) {
        return null;
      }
      if (error.statusCode == 401 || error.statusCode == 403) {
        await signOut();
        return const AuthSession.unauthenticated();
      }
      return null;
    } on Object {
      return null;
    }
  }

  Future<AuthUserProfile?> updateProfile({
    required String fullName,
    String? preferredLanguage,
  }) async {
    final current = currentSession().user;
    if (current == null || current.id == null) return null;
    final cleanName = fullName.trim();
    if (cleanName.isEmpty) return null;
    await _client.update(
      'profiles',
      match: {'id': 'eq.${current.id}'},
      body: {
        'full_name': cleanName,
        'preferred_language': ?preferredLanguage,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
    final updated = AuthUserProfile(
      id: current.id,
      fullName: cleanName,
      mobile: current.mobile,
      email: current.email,
      preferredLanguage: preferredLanguage ?? current.preferredLanguage,
      platformRole: current.platformRole,
    );
    await _persistAuthenticated(updated);
    return updated;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final clean = email.trim().toLowerCase();
    await _preferences.setString(_recoveryEmailKey, clean);
    try {
      await _client.recoverPassword(clean);
    } on ApiException catch (error) {
      throw _mapApiError(error);
    }
  }

  @override
  Future<void> sendOtp({
    required AuthIdentifierType type,
    required String identifier,
  }) async {
    final clean = identifier.trim();
    if (type == AuthIdentifierType.email) {
      await sendPasswordResetEmail(clean);
      return;
    }
    try {
      final resolved = await _client.rpc(
        'auth_email_for_mobile',
        params: {'p_mobile': clean},
        useUserToken: false,
      );
      if (resolved is String &&
          resolved.trim().isNotEmpty &&
          !resolved.endsWith('@digimala.local')) {
        await sendPasswordResetEmail(resolved);
        return;
      }
      throw const AuthFailure('otpUnavailable');
    } on AuthFailure {
      rethrow;
    } on ApiException catch (error) {
      throw _mapApiError(error);
    }
  }

  Future<void> resendRecoveryOtp() async {
    final email = (_preferences.getString(_recoveryEmailKey) ?? '').trim();
    if (email.isEmpty) {
      throw const AuthFailure('resetExpired');
    }
    await sendPasswordResetEmail(email);
  }

  Future<void> resendSignupOtp() async {
    final email = (_preferences.getString(_pendingSignupEmailKey) ?? '').trim();
    if (email.isEmpty) {
      throw const AuthFailure('resetExpired');
    }
    try {
      await _client.resendSignupOtp(email);
    } on ApiException catch (error) {
      throw _mapApiError(error);
    }
  }

  Future<AuthSession> verifySignupOtp(String code) async {
    final email = (_preferences.getString(_pendingSignupEmailKey) ?? '').trim();
    if (email.isEmpty) {
      throw const AuthFailure('resetExpired');
    }
    try {
      final payload = await _client.verifyOtp(
        email: email,
        token: code.trim(),
        type: 'signup',
      );
      if (payload.accessToken == null || payload.refreshToken == null) {
        throw const AuthFailure('invalidOtp');
      }
      await _store.saveTokens(
        accessToken: payload.accessToken!,
        refreshToken: payload.refreshToken!,
      );
      final userMap = payload.user ?? await _client.getAuthUser();
      final userId = userMap?['id'] as String?;
      if (userId == null || userId.isEmpty) {
        throw const AuthFailure('invalidOtp');
      }
      Map<String, Object?> savedMeta = const {};
      final rawMeta = _preferences.getString(_pendingSignupMetaKey);
      if (rawMeta != null && rawMeta.isNotEmpty) {
        try {
          savedMeta = (jsonDecode(rawMeta) as Map).cast<String, Object?>();
        } on Object {
          // Ignore malformed pending signup cache.
        }
      }
      final userMeta = userMap?['user_metadata'] is Map
          ? (userMap!['user_metadata'] as Map).cast<String, Object?>()
          : const <String, Object?>{};
      final fullName =
          (savedMeta['full_name'] as String?) ??
          (userMeta['full_name'] as String?) ??
          'DigiMala User';
      final mobile =
          (savedMeta['mobile'] as String?) ??
          (userMeta['mobile'] as String?) ??
          '';
      final preferredLang =
          (savedMeta['preferred_language'] as String?) ??
          (userMeta['preferred_language'] as String?) ??
          'en';

      await _ensureProfileRow(
        userId: userId,
        fullName: fullName,
        mobile: mobile,
        email: email,
        preferredLanguage: preferredLang,
      );
      final fallbackProfile = AuthUserProfile(
        id: userId,
        fullName: fullName,
        mobile: mobile,
        email: email,
        preferredLanguage: preferredLang,
      );
      final profile = await _loadProfileOrFallback(
        userId: userId,
        fallback: fallbackProfile,
      );
      await _preferences.remove(_pendingSignupEmailKey);
      await _preferences.remove(_pendingSignupMetaKey);
      return _persistAuthenticated(profile);
    } on AuthFailure {
      rethrow;
    } on ApiException catch (error) {
      if (error.statusCode == 400 ||
          error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 422) {
        throw const AuthFailure('invalidOtp');
      }
      throw _mapApiError(error);
    }
  }

  @override
  Future<void> verifyOtp(String code) async {
    final email = _preferences.getString(_recoveryEmailKey) ?? '';
    if (email.isEmpty) {
      throw const AuthFailure('resetExpired');
    }
    try {
      final payload = await _client.verifyOtp(email: email, token: code);
      if (payload.accessToken != null && payload.refreshToken != null) {
        await _store.saveTokens(
          accessToken: payload.accessToken!,
          refreshToken: payload.refreshToken!,
        );
      }
    } on ApiException catch (error) {
      if (error.statusCode == 400 ||
          error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 422) {
        throw const AuthFailure('invalidOtp');
      }
      throw _mapApiError(error);
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    try {
      await _client.updatePassword(password);
      await _preferences.remove(_recoveryEmailKey);
    } on ApiException catch (error) {
      throw _mapApiError(error);
    }
  }

  @override
  Future<AuthSession> continueAsGuest() async {
    await _store.clear();
    await _preferences.setString(
      _sessionStatusKey,
      AuthSessionStatus.guest.name,
    );
    await _preferences.remove(_profileKey);
    return const AuthSession.guest();
  }

  Future<({AuthSession? session, bool isRecovery})> handleAuthCallbackUri(
    Uri uri,
  ) async {
    if (uri.scheme != 'digimala') {
      return (session: null, isRecovery: false);
    }
    final fragmentParams = uri.fragment.isNotEmpty
        ? Uri.splitQueryString(uri.fragment)
        : const <String, String>{};
    final queryParams = uri.queryParameters;
    final accessToken =
        fragmentParams['access_token'] ?? queryParams['access_token'];
    final refreshToken =
        fragmentParams['refresh_token'] ?? queryParams['refresh_token'];
    final type = (fragmentParams['type'] ?? queryParams['type'] ?? '')
        .toLowerCase();
    final tokenHash = fragmentParams['token_hash'] ?? queryParams['token_hash'];

    if (accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty) {
      await _store.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      final userMap = await _client.getAuthUser();
      final userId = userMap?['id'] as String?;
      if (userId == null || userId.isEmpty) {
        return (session: null, isRecovery: false);
      }
      final meta = userMap?['user_metadata'] is Map
          ? (userMap!['user_metadata'] as Map).cast<String, Object?>()
          : const <String, Object?>{};
      final rawEmail = userMap?['email'] as String?;
      final safeEmail =
          rawEmail != null && !rawEmail.endsWith('@digimala.local')
          ? rawEmail
          : null;
      final fullName = (meta['full_name'] as String?) ?? 'DigiMala User';
      final mobile = (meta['mobile'] as String?) ?? '';
      final preferredLang = (meta['preferred_language'] as String?) ?? 'en';
      await _ensureProfileRow(
        userId: userId,
        fullName: fullName,
        mobile: mobile,
        email: safeEmail,
        preferredLanguage: preferredLang,
      );
      final fallback = AuthUserProfile(
        id: userId,
        fullName: fullName,
        mobile: mobile,
        email: safeEmail,
        preferredLanguage: preferredLang,
      );
      final profile = await _loadProfileOrFallback(
        userId: userId,
        fallback: fallback,
      );
      await _preferences.remove(_pendingSignupEmailKey);
      await _preferences.remove(_pendingSignupMetaKey);
      return (
        session: await _persistAuthenticated(profile),
        isRecovery: type == 'recovery',
      );
    }

    if (tokenHash != null && tokenHash.isNotEmpty && type == 'recovery') {
      return (session: null, isRecovery: true);
    }
    return (session: null, isRecovery: false);
  }

  @override
  Future<void> signOut() async {
    await _client.signOut();
    await _preferences.remove(_sessionStatusKey);
    await _preferences.remove(_profileKey);
  }

  Future<void> _ensureProfileRow({
    required String userId,
    required String fullName,
    required String mobile,
    required String? email,
    required String preferredLanguage,
  }) async {
    try {
      await _client.upsert('profiles', {
        'id': userId,
        'full_name': fullName,
        'mobile': mobile.isEmpty ? null : mobile,
        'email': email,
        'preferred_language': preferredLanguage,
      }, onConflict: 'id');
    } on ApiException {
      // Trigger on auth.users usually inserts this row; ignore if RLS forbids duplicate update.
    }
  }

  Future<AuthUserProfile?> _fetchProfile(String userId) async {
    final rows = await _client.select(
      'profiles',
      query: {
        'id': 'eq.$userId',
        'select':
            'id,full_name,mobile,email,preferred_language,platform_role,status',
        'limit': '1',
      },
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final status = (row['status'] as String? ?? 'ACTIVE').toUpperCase();
    if (status != 'ACTIVE') {
      throw const AuthFailure('accountSuspended');
    }
    return AuthUserProfile(
      id: row['id'] as String?,
      fullName: row['full_name'] as String? ?? 'DigiMala User',
      mobile: row['mobile'] as String? ?? '',
      email: row['email'] as String?,
      preferredLanguage: row['preferred_language'] as String? ?? 'en',
      platformRole: (row['platform_role'] as String? ?? '') == 'SUPER_ADMIN'
          ? PlatformRole.superAdmin
          : PlatformRole.user,
    );
  }

  Future<AuthSession> _persistAuthenticated(AuthUserProfile profile) async {
    await _preferences.setString(
      _sessionStatusKey,
      AuthSessionStatus.authenticated.name,
    );
    await _preferences.setString(_profileKey, jsonEncode(profile.toJson()));
    return AuthSession.authenticated(profile);
  }

  String _syntheticEmailForMobile(String mobile) {
    final digits = mobile.replaceAll(RegExp(r'[^0-9]'), '');
    return 'm$digits@digimala.local';
  }

  Future<AuthUserProfile?> _tryFetchProfileIgnoringDbPermission(
    String userId,
  ) async {
    try {
      return await _fetchProfile(userId);
    } on ApiException catch (error) {
      if (_isDbPermissionDenied(error)) return null;
      rethrow;
    }
  }

  Future<AuthUserProfile> _loadProfileOrFallback({
    required String userId,
    required AuthUserProfile fallback,
  }) async {
    return await _tryFetchProfileIgnoringDbPermission(userId) ?? fallback;
  }

  bool _isDbPermissionDenied(ApiException error) {
    final pgCode = (error.details?['code'] ?? '').toString();
    final msg = (error.details?['message'] ?? '').toString().toLowerCase();
    return pgCode == '42501' ||
        (error.statusCode == 403 && msg.contains('permission denied'));
  }

  AuthFailure _mapApiError(ApiException error, {bool isRegister = false}) {
    if (error.code == ApiErrorCode.networkUnavailable ||
        error.code == ApiErrorCode.timeout) {
      return const AuthFailure('networkUnavailable');
    }
    final errCode = (error.details?['error_code'] ?? '')
        .toString()
        .toLowerCase();
    final pgCode = (error.details?['code'] ?? '').toString();
    final msg =
        (error.details?['msg'] ??
                error.details?['error_description'] ??
                error.details?['message'] ??
                '')
            .toString()
            .toLowerCase();
    if (error.statusCode == 429 ||
        errCode.contains('rate_limit') ||
        msg.contains('rate limit') ||
        msg.contains('too many requests')) {
      return const AuthFailure('rateLimited');
    }
    if (pgCode == '42501' ||
        (error.statusCode == 403 && msg.contains('permission denied'))) {
      return const AuthFailure('databasePermissionError');
    }
    if (errCode == 'email_not_confirmed' ||
        msg.contains('email not confirmed') ||
        msg.contains('confirm')) {
      return const AuthFailure('emailConfirmationRequired');
    }
    if (errCode == 'weak_password' ||
        msg.contains('weak password') ||
        msg.contains('password should be')) {
      return const AuthFailure('weakPassword');
    }
    if (isRegister &&
        (errCode == 'user_already_exists' ||
            errCode == 'email_exists' ||
            msg.contains('already registered') ||
            msg.contains('already exists') ||
            error.statusCode == 422)) {
      return const AuthFailure('userExists');
    }
    if (errCode == 'invalid_credentials' ||
        msg.contains('invalid login') ||
        error.statusCode == 400 ||
        error.statusCode == 401) {
      return const AuthFailure('invalidCredentials');
    }
    return const AuthFailure('generic');
  }
}
