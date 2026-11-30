import 'package:dio/dio.dart';
import 'package:fit_motiv/core/network/api_exception.dart';

/// Thin wrapper over [Dio] that unwraps the backend envelope
/// (`{"success": true, "data": ...}`) and converts every failure into an
/// [ApiException]. Datasources use this instead of touching Dio directly.
class ApiClient {
  ApiClient(this._dio, {bool isConfigured = true})
    : _isConfigured = isConfigured;

  final Dio _dio;
  final bool _isConfigured;

  Future<Object?> get(String path, {Map<String, dynamic>? query}) {
    return _send(() => _dio.get<Object?>(path, queryParameters: query));
  }

  Future<Object?> post(String path, {Object? data}) {
    return _send(() => _dio.post<Object?>(path, data: data));
  }

  Future<Object?> put(String path, {Object? data}) {
    return _send(() => _dio.put<Object?>(path, data: data));
  }

  Future<Object?> patch(String path, {Object? data}) {
    return _send(() => _dio.patch<Object?>(path, data: data));
  }

  Future<Object?> _send(Future<Response<Object?>> Function() call) async {
    if (!_isConfigured) {
      throw const ApiException(ApiErrorKind.notConfigured);
    }
    try {
      final response = await call();
      return unwrapData(response.data);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  /// Returns `body['data']` when the body is an envelope, otherwise the body.
  static Object? unwrapData(Object? body) {
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  /// Requires a JSON object.
  static Map<String, dynamic> asMap(Object? data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(ApiErrorKind.invalidResponse);
  }

  /// Requires a JSON list of objects. Accepts a plain list or a paginated
  /// object exposing the list under `items` or `results`.
  static List<Map<String, dynamic>> asList(Object? data) {
    Object? list = data;
    if (data is Map) {
      list = data['items'] ?? data['results'];
    }
    if (list is! List) {
      throw const ApiException(ApiErrorKind.invalidResponse);
    }
    return [
      for (final item in list)
        if (item is Map)
          Map<String, dynamic>.from(item)
        else
          throw const ApiException(ApiErrorKind.invalidResponse),
    ];
  }
}

/// Lenient readers for JSON fields.
abstract final class Json {
  static String string(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return '';
    return value.toString();
  }

  static String? nullableString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static int integer(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static int? nullableInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double decimal(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static bool boolean(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }

  static DateTime? date(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return DateTime.tryParse(value)?.toLocal();
    return null;
  }
}
