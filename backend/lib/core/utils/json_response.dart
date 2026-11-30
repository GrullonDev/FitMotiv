import 'dart:convert';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import 'request_helpers.dart' show Pagination;

const _jsonHeaders = {'Content-Type': 'application/json'};

Response jsonOk(dynamic data, {int statusCode = HttpStatus.ok}) {
  return Response(
    statusCode: statusCode,
    headers: _jsonHeaders,
    body: jsonEncode({'success': true, 'data': data}),
  );
}

Response jsonCreated(dynamic data) {
  return jsonOk(data, statusCode: HttpStatus.created);
}

/// Paginated list response.
///
/// [rows] must have been fetched with `LIMIT pagination.fetchLimit`; the extra
/// row (if any) is dropped and reported as `has_more: true`.
///
/// `data` stays a bare JSON array so existing clients that read
/// `body['data'] as List` keep working; metadata goes in `pagination`.
Response jsonPaginated(
  List<Map<String, dynamic>> rows,
  Pagination pagination,
) {
  final hasMore = rows.length > pagination.limit;
  final items = hasMore ? rows.sublist(0, pagination.limit) : rows;
  return Response(
    headers: _jsonHeaders,
    body: jsonEncode({
      'success': true,
      'data': items,
      'pagination': {
        'limit': pagination.limit,
        'offset': pagination.offset,
        'count': items.length,
        'has_more': hasMore,
      },
    }),
  );
}

/// Standard error envelope:
/// `{"success": false, "message": "...", "error": {"message": "..."}}`
/// plus optional `"errors": {"field": ["msg"]}`.
///
/// `message` is duplicated at the top level because the Flutter client's
/// `ApiErrorHandler` reads `data['message']`; `error.message` is kept for
/// backward compatibility.
Response jsonError(
  String message, {
  int statusCode = HttpStatus.badRequest,
  Map<String, List<String>>? fieldErrors,
}) {
  final body = <String, dynamic>{
    'success': false,
    'message': message,
    'error': {'message': message},
    if (fieldErrors != null && fieldErrors.isNotEmpty) 'errors': fieldErrors,
  };
  return Response(
    statusCode: statusCode,
    headers: _jsonHeaders,
    body: jsonEncode(body),
  );
}

Response jsonNotFound([String message = 'Resource not found']) {
  return jsonError(message, statusCode: HttpStatus.notFound);
}

Response jsonUnauthorized([String message = 'Authentication required']) {
  return jsonError(message, statusCode: HttpStatus.unauthorized);
}

Response jsonForbidden([String message = 'Access denied']) {
  return jsonError(message, statusCode: HttpStatus.forbidden);
}

Response jsonTooManyRequests([String message = 'Too many requests']) {
  return jsonError(message, statusCode: HttpStatus.tooManyRequests);
}

Response methodNotAllowed() {
  return jsonError(
    'Method not allowed',
    statusCode: HttpStatus.methodNotAllowed,
  );
}
