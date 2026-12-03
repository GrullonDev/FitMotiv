import 'package:dio/dio.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/network/accept_language_interceptor.dart';
import 'package:fit_motiv/core/network/auth_interceptor.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:flutter/foundation.dart';

/// Creates the single application [Dio] client.
Dio createDio({
  required AppConfig config,
  required TokenStorage tokenStorage,
  String Function()? languageTag,
  void Function()? onSessionExpired,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.receiveTimeout,
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    ),
  );

  if (languageTag != null) {
    dio.interceptors.add(AcceptLanguageInterceptor(languageTag));
  }
  dio.interceptors.add(
    AuthInterceptor(
      tokenStorage: tokenStorage,
      dio: dio,
      onSessionExpired: onSessionExpired,
    ),
  );

  if (config.httpLogging) {
    dio.interceptors.add(_SafeLogInterceptor());
  }
  return dio;
}

/// Logs only method, path and status. Never headers, bodies or tokens.
class _SafeLogInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final request = response.requestOptions;
    debugPrint(
      '[HTTP] ${request.method} ${request.path} -> '
      '${response.statusCode}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final request = err.requestOptions;
    debugPrint(
      '[HTTP] ${request.method} ${request.path} -> '
      '${err.response?.statusCode ?? err.type.name}',
    );
    handler.next(err);
  }
}
