import 'dart:async';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import '../config/env.dart';
import '../utils/api_exception.dart';
import '../utils/json_response.dart';

/// Converts exceptions thrown by handlers into the standard error envelope.
///
/// - [ApiException] -> its status code and message.
/// - [ConfigException] (server not initialized) -> 503.
/// - [TimeoutException] (DB pool/query timeout) -> 503.
/// - anything else -> 500 with a generic message. Only the exception type
///   and stack trace are logged — never request bodies, tokens or the
///   exception message (PostgreSQL messages can contain user data).
Middleware errorHandler() {
  return (handler) {
    return (context) async {
      try {
        return await handler(context);
      } on ApiException catch (e) {
        return jsonError(
          e.message,
          statusCode: e.statusCode,
          fieldErrors: e.fieldErrors,
        );
      } on TimeoutException {
        // DB pool/query timeout under load: retryable, not a server bug.
        stderr.writeln(
          '[Error] ${context.request.method.value} '
          '${context.request.uri.path}: TimeoutException',
        );
        return jsonError(
          'Service temporarily unavailable',
          statusCode: HttpStatus.serviceUnavailable,
        );
      } on ConfigException {
        return jsonError(
          'Service unavailable',
          statusCode: HttpStatus.serviceUnavailable,
        );
      } on Object catch (e, stackTrace) {
        stderr.writeln(
          '[Error] ${context.request.method.value} '
          '${context.request.uri.path}: ${e.runtimeType}\n$stackTrace',
        );
        return jsonError(
          'Internal server error',
          statusCode: HttpStatus.internalServerError,
        );
      }
    };
  };
}
