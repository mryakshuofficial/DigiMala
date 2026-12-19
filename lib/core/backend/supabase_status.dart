import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sync/sync_controller.dart';
import 'backend_environment.dart';
import 'backend_repository_providers.dart';
import 'backend_session_store.dart';

enum SupabaseConnectionState {
  localMode,
  missingConfig,
  reachable,
  unauthorized,
  unavailable,
}

class SupabaseConnectionStatus {
  const SupabaseConnectionStatus({
    required this.state,
    required this.message,
    this.statusCode,
  });

  final SupabaseConnectionState state;
  final String message;
  final int? statusCode;

  bool get canReachProject => switch (state) {
    SupabaseConnectionState.reachable ||
    SupabaseConnectionState.unauthorized => true,
    _ => false,
  };
}

final supabaseConnectionStatusProvider =
    FutureProvider.autoDispose<SupabaseConnectionStatus>((ref) async {
      final environment = ref.watch(backendEnvironmentProvider);
      final store = ref.watch(backendSessionStoreProvider);
      return SupabaseStatusClient(environment, sessionStore: store).check();
    });

class SupabaseStatusClient {
  SupabaseStatusClient(
    this._environment, {
    this.sessionStore,
    HttpClient? httpClient,
    this.timeout = const Duration(seconds: 8),
  }) : _httpClient = httpClient ?? HttpClient();

  final BackendEnvironment _environment;
  final BackendSessionStore? sessionStore;
  final HttpClient _httpClient;
  final Duration timeout;

  Future<SupabaseConnectionStatus> check() async {
    if (_environment.mode == BackendMode.local) {
      return const SupabaseConnectionStatus(
        state: SupabaseConnectionState.localMode,
        message: 'Local mode',
      );
    }
    if (!_environment.hasSupabaseClientConfig) {
      return const SupabaseConnectionStatus(
        state: SupabaseConnectionState.missingConfig,
        message: 'Supabase URL/key missing',
      );
    }

    final uri = _environment.supabaseUri.replace(
      path: '/rest/v1/workspaces',
      queryParameters: const {'select': 'id', 'limit': '1'},
    );

    try {
      final userToken = await sessionStore?.readAccessToken();
      final bearer = (userToken != null && userToken.isNotEmpty)
          ? userToken
          : _environment.supabaseAnonKey;
      final request = await _httpClient.getUrl(uri).timeout(timeout);
      request.headers.set('apikey', _environment.supabaseAnonKey);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.value);

      final response = await request.close().timeout(timeout);
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return SupabaseConnectionStatus(
          state: SupabaseConnectionState.reachable,
          message: 'Supabase reachable',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        return SupabaseConnectionStatus(
          state: SupabaseConnectionState.unauthorized,
          message: 'Supabase connected (RLS active)',
          statusCode: response.statusCode,
        );
      }

      return SupabaseConnectionStatus(
        state: SupabaseConnectionState.unavailable,
        message: _shortBody(body, fallback: 'Supabase unavailable'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      return const SupabaseConnectionStatus(
        state: SupabaseConnectionState.unavailable,
        message: 'Supabase check timed out',
      );
    } on SocketException {
      return const SupabaseConnectionStatus(
        state: SupabaseConnectionState.unavailable,
        message: 'Network unavailable',
      );
    } on Object {
      return const SupabaseConnectionStatus(
        state: SupabaseConnectionState.unavailable,
        message: 'Supabase check failed',
      );
    }
  }

  static String _shortBody(String body, {required String fallback}) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return fallback;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['message'] is String) {
        return (decoded['message'] as String).trim();
      }
    } on Object {
      // Fall through to raw snippet.
    }
    return trimmed.length <= 80 ? trimmed : '${trimmed.substring(0, 80)}…';
  }
}
