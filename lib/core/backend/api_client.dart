import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_error.dart';
import 'backend_environment.dart';

typedef AccessTokenProvider = FutureOr<String?> Function();
typedef SessionRefreshHandler = FutureOr<String?> Function();

class ApiResponse<T> {
  const ApiResponse({
    required this.data,
    this.statusCode,
    this.headers = const {},
  });

  final T data;
  final int? statusCode;
  final Map<String, List<String>> headers;
}

class ApiClient {
  ApiClient({
    required this.environment,
    this.accessTokenProvider,
    this.refreshSession,
    this.timeout = const Duration(seconds: 20),
    HttpClient? httpClient,
  }) : httpClient = httpClient ?? HttpClient();

  final BackendEnvironment environment;
  final AccessTokenProvider? accessTokenProvider;
  final SessionRefreshHandler? refreshSession;
  final Duration timeout;
  final HttpClient httpClient;

  Future<ApiResponse<Object?>> get(
    String path, {
    Map<String, Object?> query = const {},
  }) => _send('GET', path, query: query);

  Future<ApiResponse<Object?>> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<ApiResponse<Object?>> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<ApiResponse<Object?>> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<ApiResponse<Object?>> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: body);

  Future<ApiResponse<Object?>> _send(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    Object? body,
    bool retriedAfterRefresh = false,
  }) async {
    final uri = _buildUri(path, query);
    try {
      final request = await httpClient.openUrl(method, uri).timeout(timeout);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.value);
      final token = await accessTokenProvider?.call();
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(timeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      final decoded = text.trim().isEmpty ? null : jsonDecode(text);

      if (response.statusCode == 401 &&
          refreshSession != null &&
          !retriedAfterRefresh) {
        final refreshed = await refreshSession!.call();
        if (refreshed != null && refreshed.isNotEmpty) {
          return _send(
            method,
            path,
            query: query,
            body: body,
            retriedAfterRefresh: true,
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

      return ApiResponse<Object?>(
        data: decoded,
        statusCode: response.statusCode,
        headers: _headersOf(response.headers),
      );
    } on TimeoutException {
      throw const ApiException(ApiErrorCode.timeout);
    } on SocketException {
      throw const ApiException(ApiErrorCode.networkUnavailable);
    } on FormatException {
      throw const ApiException(ApiErrorCode.unknown);
    }
  }

  Uri _buildUri(String path, Map<String, Object?> query) {
    final base = environment.baseUri;
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return base.replace(
      path: '${base.path.replaceAll(RegExp(r'/$'), '')}/$normalizedPath',
      queryParameters: {
        ...base.queryParameters,
        for (final entry in query.entries)
          if (entry.value != null) entry.key: entry.value.toString(),
      },
    );
  }

  Map<String, List<String>> _headersOf(HttpHeaders headers) {
    final values = <String, List<String>>{};
    headers.forEach((name, value) => values[name] = value);
    return values;
  }
}
