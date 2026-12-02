import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_frog/dart_frog.dart';

import 'api_exception.dart';

export 'api_exception.dart';

/// Maximum accepted JSON request body size (1 MiB).
const maxJsonBodyBytes = 1024 * 1024;

/// Reads the request body as a JSON object.
///
/// - Empty / whitespace-only body -> `{}`.
/// - Body larger than [maxJsonBodyBytes] -> [PayloadTooLargeException] (413).
///   Enforced from `Content-Length` and while streaming, so an oversized body
///   is never fully buffered.
/// - Body that is not valid UTF-8, malformed JSON, or JSON that is not an
///   object -> [BadRequestException] (400).
Future<Map<String, dynamic>> parseJsonBody(RequestContext context) async {
  final request = context.request;
  final declaredLength = int.tryParse(
    request.headers['content-length']?.trim() ?? '',
  );
  if (declaredLength != null && declaredLength > maxJsonBodyBytes) {
    throw const PayloadTooLargeException('Request body is too large');
  }
  final bytes = await readBodyBytes(request.bytes());
  return decodeJsonBytes(bytes);
}

/// Collects [stream] into a single list, failing with
/// [PayloadTooLargeException] as soon as more than [maxBytes] arrive.
Future<List<int>> readBodyBytes(
  Stream<List<int>> stream, {
  int maxBytes = maxJsonBodyBytes,
}) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (builder.length + chunk.length > maxBytes) {
      throw const PayloadTooLargeException('Request body is too large');
    }
    builder.add(chunk);
  }
  return builder.takeBytes();
}

/// Decodes UTF-8 [bytes] as a JSON object (see [decodeJsonObject]).
Map<String, dynamic> decodeJsonBytes(List<int> bytes) {
  if (bytes.length > maxJsonBodyBytes) {
    throw const PayloadTooLargeException('Request body is too large');
  }
  final String body;
  try {
    body = utf8.decode(bytes);
  } on FormatException {
    throw BadRequestException('Invalid JSON body');
  }
  return decodeJsonObject(body);
}

/// Pure decoding logic behind [parseJsonBody] (exposed for unit tests).
Map<String, dynamic> decodeJsonObject(String body) {
  if (utf8.encode(body).length > maxJsonBodyBytes) {
    throw const PayloadTooLargeException('Request body is too large');
  }
  if (body.trim().isEmpty) return <String, dynamic>{};

  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw BadRequestException('Invalid JSON body');
  }
  if (decoded is! Map<String, dynamic>) {
    throw BadRequestException('Request body must be a JSON object');
  }
  return decoded;
}

// ---------------------------------------------------------------------------
// Query-string readers
// ---------------------------------------------------------------------------

/// Reads an optional text query parameter (e.g. `category`).
///
/// Returns null when absent or blank. Values containing control characters
/// (NUL is rejected by PostgreSQL text parameters) or longer than
/// [maxLength] -> [BadRequestException] (400). The value is trimmed.
String? readQueryString(
  Map<String, String> query,
  String key, {
  int maxLength = 100,
}) {
  final raw = query[key];
  if (raw == null) return null;
  if (_controlChars.hasMatch(raw) ||
      raw.contains('\n') ||
      raw.contains('\r') ||
      raw.contains('\t')) {
    throw BadRequestException('Invalid query parameter: $key', field: key);
  }
  final value = raw.trim();
  if (value.isEmpty) return null;
  if (value.length > maxLength) {
    throw BadRequestException(
      'Query parameter $key must be at most $maxLength characters',
      field: key,
    );
  }
  return value;
}

// ---------------------------------------------------------------------------
// Typed field readers. They throw BadRequestException (400) on a wrong type
// instead of letting a TypeError escape as a 500.
// ---------------------------------------------------------------------------

/// Reads an optional string field. Returns null when absent or null.
/// The value is passed through [sanitize]. Enforces [maxLength] after
/// sanitizing.
String? readString(
  Map<String, dynamic> body,
  String field, {
  int maxLength = 1000,
}) {
  final value = body[field];
  if (value == null) return null;
  if (value is! String) {
    throw BadRequestException('$field must be a string', field: field);
  }
  final clean = sanitize(value);
  if (clean.length > maxLength) {
    throw BadRequestException(
      '$field must be at most $maxLength characters',
      field: field,
    );
  }
  return clean;
}

/// Reads a required, non-empty string field (after sanitizing).
String readRequiredString(
  Map<String, dynamic> body,
  String field, {
  String? label,
  int maxLength = 1000,
}) {
  final value = readString(body, field, maxLength: maxLength);
  if (value == null || value.isEmpty) {
    throw BadRequestException('${label ?? field} is required', field: field);
  }
  return value;
}

/// Reads an optional integer field. Accepts JSON numbers without a
/// fractional part (e.g. `3` or `3.0`).
int? readInt(
  Map<String, dynamic> body,
  String field, {
  int? min,
  int? max,
}) {
  final value = body[field];
  if (value == null) return null;
  if (value is! num || value is double && value != value.truncateToDouble()) {
    throw BadRequestException('$field must be an integer', field: field);
  }
  final result = value.toInt();
  _checkRange(field, result, min, max);
  return result;
}

/// Reads an optional numeric field as a double.
double? readDouble(
  Map<String, dynamic> body,
  String field, {
  double? min,
  double? max,
}) {
  final value = body[field];
  if (value == null) return null;
  if (value is! num || value.isNaN || value.isInfinite) {
    throw BadRequestException('$field must be a number', field: field);
  }
  final result = value.toDouble();
  _checkRange(field, result, min, max);
  return result;
}

/// Reads an optional boolean field.
bool? readBool(Map<String, dynamic> body, String field) {
  final value = body[field];
  if (value == null) return null;
  if (value is! bool) {
    throw BadRequestException('$field must be a boolean', field: field);
  }
  return value;
}

/// Reads an optional ISO-8601 date/time field.
DateTime? readDateTime(Map<String, dynamic> body, String field) {
  final value = body[field];
  if (value == null) return null;
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw BadRequestException(
      '$field must be an ISO-8601 date string',
      field: field,
    );
  }
  return parsed.toUtc();
}

void _checkRange(String field, num value, num? min, num? max) {
  if (min != null && value < min) {
    throw BadRequestException('$field must be >= $min', field: field);
  }
  if (max != null && value > max) {
    throw BadRequestException('$field must be <= $max', field: field);
  }
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

final _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

String? validateEmail(String? email) {
  if (email == null || email.isEmpty) return 'Email is required';
  if (email.length > 254) return 'Invalid email format';
  if (!_emailRegex.hasMatch(email)) return 'Invalid email format';
  return null;
}

String? validatePassword(String? password) {
  if (password == null || password.isEmpty) return 'Password is required';
  if (password.length < 8) return 'Password must be at least 8 characters';
  if (password.length > 128) return 'Password must be at most 128 characters';
  if (!RegExp('[A-Z]').hasMatch(password)) {
    return 'Password must contain at least one uppercase letter';
  }
  if (!RegExp('[a-z]').hasMatch(password)) {
    return 'Password must contain at least one lowercase letter';
  }
  if (!RegExp('[0-9]').hasMatch(password)) {
    return 'Password must contain at least one digit';
  }
  return null;
}

String? validateRequired(String? value, String fieldName) {
  if (value == null || value.trim().isEmpty) return '$fieldName is required';
  return null;
}

final _uuidRegex = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// True if [value] is a canonical UUID string. Used to turn malformed ids
/// into 404/400 instead of a PostgreSQL cast error (500).
bool isValidUuid(String value) => _uuidRegex.hasMatch(value);

// Control characters except tab (\x09), LF (\x0A) and CR (\x0D). NUL in
// particular is rejected by PostgreSQL text columns.
final _controlChars = RegExp('[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
// Only tag-like sequences ("<b>", "</div>", "<script ...>"), so plain text
// such as "a < b > c" or "5<10" is preserved.
final _htmlTags = RegExp(r'<\/?[a-zA-Z][^<>]*>');

/// Normalizes user-provided text: removes control characters and HTML tags,
/// then trims surrounding whitespace.
///
/// This is defence in depth for stored text that other clients might render;
/// SQL injection is prevented by parameterized queries, not by this function.
String sanitize(String input) {
  return input.replaceAll(_controlChars, '').replaceAll(_htmlTags, '').trim();
}

// ---------------------------------------------------------------------------
// Pagination
// ---------------------------------------------------------------------------

/// Limit/offset pagination parsed from query parameters.
class Pagination {
  const Pagination({required this.limit, required this.offset});

  /// Parses `limit` and `offset` from [query].
  ///
  /// - Missing -> defaults (`limit` = [defaultLimit], `offset` = 0).
  /// - Non-integer -> [BadRequestException].
  /// - Out of range -> clamped (`limit` to [1, maxLimit], `offset` to >= 0).
  factory Pagination.fromQuery(
    Map<String, String> query, {
    int defaultLimit = Pagination.defaultLimit,
    int maxLimit = Pagination.maxLimit,
  }) {
    final limit = _parse(query, 'limit') ?? defaultLimit;
    final offset = _parse(query, 'offset') ?? 0;
    return Pagination(
      limit: limit.clamp(1, maxLimit),
      offset: offset < 0 ? 0 : offset,
    );
  }

  static const defaultLimit = 50;
  static const maxLimit = 100;

  final int limit;
  final int offset;

  /// Rows to request from the database: one extra row tells whether another
  /// page exists.
  int get fetchLimit => limit + 1;

  static int? _parse(Map<String, String> query, String key) {
    final raw = query[key];
    if (raw == null || raw.trim().isEmpty) return null;
    final value = int.tryParse(raw.trim());
    if (value == null) {
      throw BadRequestException(
        'Invalid pagination parameter: $key',
        field: key,
      );
    }
    return value;
  }
}
