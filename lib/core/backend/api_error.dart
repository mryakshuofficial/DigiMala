enum ApiErrorCode {
  networkUnavailable,
  unauthorized,
  forbidden,
  notFound,
  validationError,
  conflict,
  rateLimited,
  serverError,
  timeout,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException(this.code, {this.statusCode, this.details});

  final ApiErrorCode code;
  final int? statusCode;
  final Map<String, Object?>? details;

  @override
  String toString() => 'ApiException(${code.name}, statusCode: $statusCode)';
}

ApiErrorCode apiErrorFromStatus(int statusCode) {
  if (statusCode == 401) return ApiErrorCode.unauthorized;
  if (statusCode == 403) return ApiErrorCode.forbidden;
  if (statusCode == 404) return ApiErrorCode.notFound;
  if (statusCode == 409) return ApiErrorCode.conflict;
  if (statusCode == 422 || statusCode == 400) {
    return ApiErrorCode.validationError;
  }
  if (statusCode == 429) return ApiErrorCode.rateLimited;
  if (statusCode >= 500) return ApiErrorCode.serverError;
  return ApiErrorCode.unknown;
}
