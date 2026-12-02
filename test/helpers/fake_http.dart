import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef FakeHandler = Future<ResponseBody> Function(RequestOptions options);

/// Hand-written Dio adapter: records requests and answers via [handler].
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  FakeHandler handler;
  final List<RequestOptions> requests = [];

  /// `Authorization` header as it was when each request was sent (the
  /// interceptor reuses and mutates RequestOptions on retry).
  final List<String?> sentAuth = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    sentAuth.add(options.headers['Authorization'] as String?);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(int status, Object body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody ok(Object data, {int status = 200}) =>
    jsonBody(status, {'success': true, 'data': data});

ResponseBody failure(int status, String message) => jsonBody(status, {
  'success': false,
  'error': {'message': message},
});

Never connectionError(RequestOptions options) {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'Connection refused',
  );
}

Dio fakeDio(FakeHttpAdapter adapter, {String baseUrl = 'http://api.test'}) {
  return Dio(BaseOptions(baseUrl: baseUrl))..httpClientAdapter = adapter;
}
