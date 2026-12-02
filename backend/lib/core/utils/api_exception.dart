import 'dart:io';

/// An error that maps directly to an HTTP error response.
///
/// Thrown by request helpers and repositories; converted into the standard
/// error envelope by `errorHandler()` (see core/middleware/error_handler.dart).
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.fieldErrors});

  final int statusCode;
  final String message;

  /// Optional per-field messages, rendered as `errors: {field: [msg]}`.
  final Map<String, List<String>>? fieldErrors;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// 400 Bad Request.
class BadRequestException extends ApiException {
  BadRequestException(String message, {String? field})
    : super(
        HttpStatus.badRequest,
        message,
        fieldErrors: field == null
            ? null
            : {
                field: [message],
              },
      );
}

/// 409 Conflict.
class ConflictException extends ApiException {
  const ConflictException(String message) : super(HttpStatus.conflict, message);
}

/// 413 Payload Too Large.
class PayloadTooLargeException extends ApiException {
  const PayloadTooLargeException(String message)
    : super(HttpStatus.requestEntityTooLarge, message);
}
