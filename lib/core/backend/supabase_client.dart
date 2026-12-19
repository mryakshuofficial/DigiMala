import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_error.dart';
import 'backend_environment.dart';
import 'backend_session_store.dart';

class SupabaseAuthPayload {
  const SupabaseAuthPayload({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.emailConfirmed = true,
  });

  final String? accessToken;
  final String? refreshToken;
  final Map<String, Object?>? user;
  final bool emailConfirmed;
}

class SupabaseHttpClient {
  SupabaseHttpClient(
    this._environment,
    this._store, {
    HttpClient? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _httpClient = httpClient ?? HttpClient();

  final BackendEnvironment _environment;
  final BackendSessionStore _store;
  final HttpClient _httpClient;
  final Duration timeout;
  Future<String?>? _refreshInFlight;

  static const authRedirectUri = 'digimala://auth-callback';

  bool get isConfigured => _environment.canUseSupabase;

  // ------------------------------------------------------------------ Auth

  Future<bool?> isAutoConfirmEnabled() async {
    try {
      final data = await _sendRaw(
        'GET',
        '/auth/v1/settings',
        useUserToken: false,
      );
      if (data is Map && data['mailer_autoconfirm'] is bool) {
        return data['mailer_autoconfirm'] as bool;
      }
      return null;
    } on Object {
      return null;
    }
  }

  Future<SupabaseAuthPayload> signUp({
    required String email,
    required String password,
    required Map<String, Object?> metadata,
  }) async {
    final data = await _sendRaw(
      'POST',
      '/auth/v1/signup',
      query: const {'redirect_to': authRedirectUri},
      body: {'email': email.trim(), 'password': password, 'data': metadata},
      useUserToken: false,
    );
    return _parseAuthPayload(data);
  }

  Future<SupabaseAuthPayload> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final data = await _sendRaw(
      'POST',
      '/auth/v1/token',
      query: const {'grant_type': 'password'},
      body: {'email': email.trim(), 'password': password},
      useUserToken: false,
    );
    return _parseAuthPayload(data);
  }

  Future<String?> refreshAccessToken() {
    return _refreshInFlight ??= _doRefresh().whenComplete(
      () => _refreshInFlight = null,
    );
  }

  Future<String?> _doRefresh() async {
    final refreshToken = await _store.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final data = await _sendRaw(
        'POST',
        '/auth/v1/token',
        query: const {'grant_type': 'refresh_token'},
        body: {'refresh_token': refreshToken},
        useUserToken: false,
        allowRefreshRetry: false,
      );
      final payload = _parseAuthPayload(data);
      if (payload.accessToken != null && payload.refreshToken != null) {
        await _store.saveTokens(
          accessToken: payload.accessToken!,
          refreshToken: payload.refreshToken!,
        );
        return payload.accessToken;
      }
      return null;
    } on ApiException catch (error) {
      if (error.statusCode == 400 || error.statusCode == 401) {
        await _store.clear();
      }
      return null;
    } on Object {
      return null;
    }
  }

  Future<Map<String, Object?>?> getAuthUser() async {
    final data = await _sendRaw('GET', '/auth/v1/user');
    return data is Map ? data.cast<String, Object?>() : null;
  }

  Future<void> updatePassword(String password) async {
    await _sendRaw('PUT', '/auth/v1/user', body: {'password': password});
  }

  Future<void> recoverPassword(String email) async {
    await _sendRaw(
      'POST',
      '/auth/v1/recover',
      query: const {'redirect_to': authRedirectUri},
      body: {'email': email.trim()},
      useUserToken: false,
    );
  }

  Future<void> resendSignupOtp(String email) async {
    await _sendRaw(
      'POST',
      '/auth/v1/resend',
      query: const {'redirect_to': authRedirectUri},
      body: {'type': 'signup', 'email': email.trim()},
      useUserToken: false,
    );
  }

  Future<SupabaseAuthPayload> verifyOtp({
    required String email,
    required String token,
    String type = 'recovery',
  }) async {
    final data = await _sendRaw(
      'POST',
      '/auth/v1/verify',
      body: {'email': email.trim(), 'token': token.trim(), 'type': type},
      useUserToken: false,
    );
    return _parseAuthPayload(data);
  }

  Future<void> signOut() async {
    try {
      final token = await _store.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await _sendRaw('POST', '/auth/v1/logout', allowRefreshRetry: false);
      }
    } on Object {
      // Clear local tokens even if server revocation fails while offline.
    } finally {
      await _store.clear();
    }
  }

  // ------------------------------------------------------------- PostgREST

  Future<List<Map<String, Object?>>> select(
    String table, {
    Map<String, String> query = const {},
    bool useUserToken = true,
  }) async {
    final data = await _sendRaw(
      'GET',
      '/rest/v1/$table',
      query: query,
      useUserToken: useUserToken,
    );
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) item.cast<String, Object?>(),
      ];
    }
    return const [];
  }

  Future<List<Map<String, Object?>>> upsert(
    String table,
    Object body, {
    String? onConflict,
  }) async {
    final data = await _sendRaw(
      'POST',
      '/rest/v1/$table',
      query: {
        if (onConflict != null && onConflict.isNotEmpty)
          'on_conflict': onConflict,
      },
      body: body,
      headers: const {
        'Prefer': 'resolution=merge-duplicates,return=representation',
      },
    );
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) item.cast<String, Object?>(),
      ];
    }
    if (data is Map) return [data.cast<String, Object?>()];
    return const [];
  }

  Future<List<Map<String, Object?>>> update(
    String table, {
    required Map<String, String> match,
    required Map<String, Object?> body,
  }) async {
    final data = await _sendRaw(
      'PATCH',
      '/rest/v1/$table',
      query: match,
      body: body,
      headers: const {'Prefer': 'return=representation'},
    );
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) item.cast<String, Object?>(),
      ];
    }
    return const [];
  }

  Future<void> delete(
    String table, {
    required Map<String, String> match,
  }) async {
    await _sendRaw('DELETE', '/rest/v1/$table', query: match);
  }

  Future<Object?> rpc(
    String functionName, {
    Map<String, Object?> params = const {},
    bool useUserToken = true,
  }) {
    return _sendRaw(
      'POST',
      '/rest/v1/rpc/$functionName',
      body: params,
      useUserToken: useUserToken,
    );
  }

  // --------------------------------------------------------------- Transport

  Future<Object?> _sendRaw(
    String method,
    String path, {
    Map<String, String> query = const {},
    Object? body,
    Map<String, String> headers = const {},
    bool useUserToken = true,
    bool allowRefreshRetry = true,
  }) async {
    if (!_environment.hasSupabaseClientConfig) {
      throw const ApiException(ApiErrorCode.unknown);
    }
    final base = _environment.supabaseUri;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = base.replace(
      path: '${base.path.replaceAll(RegExp(r'/$'), '')}$cleanPath',
      queryParameters: query.isEmpty ? null : query,
    );

    try {
      final request = await _httpClient.openUrl(method, uri).timeout(timeout);
      request.headers.set('apikey', _environment.supabaseAnonKey);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.value);
      final token = useUserToken ? await _store.readAccessToken() : null;
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${(token != null && token.isNotEmpty) ? token : _environment.supabaseAnonKey}',
      );
      headers.forEach(request.headers.set);
      if (body != null) {
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(timeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      Object? decoded;
      if (text.trim().isNotEmpty) {
        try {
          decoded = jsonDecode(text);
        } on FormatException {
          decoded = {'message': text};
        }
      }

      if (response.statusCode == 401 && useUserToken && allowRefreshRetry) {
        final refreshed = await refreshAccessToken();
        if (refreshed != null && refreshed.isNotEmpty) {
          return _sendRaw(
            method,
            path,
            query: query,
            body: body,
            headers: headers,
            useUserToken: useUserToken,
            allowRefreshRetry: false,
          );
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          apiErrorFromStatus(response.statusCode),
          statusCode: response.statusCode,
          details: decoded is Map ? decoded.cast<String, Object?>() : null,
        );
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException(ApiErrorCode.timeout);
    } on SocketException {
      throw const ApiException(ApiErrorCode.networkUnavailable);
    }
  }

  SupabaseAuthPayload _parseAuthPayload(Object? data) {
    if (data is! Map) {
      return const SupabaseAuthPayload(
        accessToken: null,
        refreshToken: null,
        user: null,
      );
    }
    final map = data.cast<String, Object?>();
    final sessionMap = map['session'] is Map
        ? (map['session'] as Map).cast<String, Object?>()
        : map;
    final accessToken = sessionMap['access_token'] as String?;
    final refreshToken = sessionMap['refresh_token'] as String?;
    final user = (map['user'] is Map)
        ? (map['user'] as Map).cast<String, Object?>()
        : (sessionMap['user'] is Map)
        ? (sessionMap['user'] as Map).cast<String, Object?>()
        : null;
    return SupabaseAuthPayload(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: user,
      emailConfirmed: accessToken != null && accessToken.isNotEmpty,
    );
  }
}
