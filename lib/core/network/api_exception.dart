import 'package:dio/dio.dart';

/// Category of an API failure, used to pick a localized message in the UI.
enum ApiErrorKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  rateLimited,
  server,
  invalidResponse,
  notConfigured,
  unknown,
}

/// Error thrown by every datasource. Never swallowed into empty results.
class ApiException implements Exception {
  const ApiException(this.kind, {this.message, this.statusCode});

  /// Maps a [DioException] to an [ApiException], keeping the server-provided
  /// `error.message` when present. Never includes request headers/bodies.
  factory ApiException.fromDio(DioException error) {
    final inner = error.error;
    if (inner is ApiException) return inner;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorKind.timeout);
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorKind.network);
      case DioExceptionType.cancel:
        return const ApiException(ApiErrorKind.unknown);
      case DioExceptionType.badCertificate:
        return const ApiException(ApiErrorKind.network);
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }

    final status = error.response?.statusCode;
    if (status == null) {
      return const ApiException(ApiErrorKind.network);
    }
    final message = serverMessage(error.response?.data);
    final kind = switch (status) {
      400 || 422 => ApiErrorKind.validation,
      401 => ApiErrorKind.unauthorized,
      403 => ApiErrorKind.forbidden,
      404 => ApiErrorKind.notFound,
      408 => ApiErrorKind.timeout,
      409 => ApiErrorKind.conflict,
      429 => ApiErrorKind.rateLimited,
      >= 500 => ApiErrorKind.server,
      _ => ApiErrorKind.unknown,
    };
    return ApiException(kind, message: message, statusCode: status);
  }

  /// Extracts `error.message` from the backend error envelope.
  static String? serverMessage(Object? body) {
    if (body is Map) {
      final error = body['error'];
      if (error is Map && error['message'] is String) {
        return error['message'] as String;
      }
      if (body['message'] is String) return body['message'] as String;
    }
    return null;
  }

  final ApiErrorKind kind;

  /// Server-provided, user-facing message (may be null).
  final String? message;
  final int? statusCode;

  @override
  String toString() =>
      'ApiException($kind, status: $statusCode, message: $message)';
}
