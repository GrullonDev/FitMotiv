import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';

/// Attaches the access token and transparently refreshes it on 401.
///
/// Guarantees (see test/core/network/auth_interceptor_test.dart):
/// * The refresh call uses a separate [Dio] without this interceptor, so a
///   failing refresh can never re-enter the interceptor (no loop).
/// * Concurrent 401s share a single in-flight refresh.
/// * Each original request is retried at most once ([retriedKey]); a second
///   401 ends the session.
/// * Only a 401/403 from the refresh endpoint ends the session: tokens are
///   cleared and [onSessionExpired] is invoked once (only if tokens were
///   still stored, so late 401s do not notify twice). Network errors, 429,
///   5xx and malformed refresh responses keep the tokens and surface as a
///   retryable [ApiException].
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required Dio dio,
    Dio? refreshDio,
    this.onSessionExpired,
  }) : _tokenStorage = tokenStorage,
       _dio = dio,
       _refreshDio =
           refreshDio ??
           Dio(
             BaseOptions(
               baseUrl: dio.options.baseUrl,
               connectTimeout: dio.options.connectTimeout,
               receiveTimeout: dio.options.receiveTimeout,
               sendTimeout: dio.options.sendTimeout,
               headers: const {'Accept': 'application/json'},
               contentType: Headers.jsonContentType,
             ),
           );

  static const refreshPath = '/api/v1/auth/refresh';
  static const logoutPath = '/api/v1/auth/logout';
  static const retriedKey = 'fitmotiv_auth_retried';
  static const _publicAuthPaths = [
    '/api/v1/auth/login',
    '/api/v1/auth/register',
    refreshPath,
  ];

  final TokenStorage _tokenStorage;
  final Dio _dio;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;

  Future<_RefreshResult>? _inFlightRefresh;

  static bool _isPublicAuthPath(String path) {
    return _publicAuthPaths.any(path.endsWith);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublicAuthPath(options.path)) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || _isPublicAuthPath(options.path)) {
      handler.next(err);
      return;
    }

    if (options.extra[retriedKey] == true) {
      // The freshly refreshed token was rejected too: the session is over.
      await _expireSession();
      handler.next(err);
      return;
    }

    final sentHeader = options.headers['Authorization'];
    final currentToken = await _tokenStorage.getAccessToken();
    String? tokenForRetry;

    if (currentToken != null &&
        currentToken.isNotEmpty &&
        sentHeader != 'Bearer $currentToken') {
      // Another request already refreshed the token while this one was in
      // flight: just retry with the current token.
      tokenForRetry = currentToken;
    } else {
      final result = await _refreshOnce();
      switch (result) {
        case _RefreshSuccess(:final accessToken):
          tokenForRetry = accessToken;
        case _RefreshRejected():
          handler.next(err);
          return;
        case _RefreshUnavailable(:final error):
          handler.next(err.copyWith(error: error));
          return;
      }
    }

    options.headers['Authorization'] = 'Bearer $tokenForRetry';
    options.extra[retriedKey] = true;
    await _refreshLogoutBody(options);
    try {
      final response = await _dio.fetch<Object?>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// A logout retried after a refresh must revoke the NEW refresh token:
  /// the one in the original body was just rotated (already revoked), and
  /// sending it would leave the new token valid server-side.
  Future<void> _refreshLogoutBody(RequestOptions options) async {
    final data = options.data;
    if (!options.path.endsWith(logoutPath) ||
        data is! Map ||
        !data.containsKey('refresh_token')) {
      return;
    }
    final current = await _tokenStorage.getRefreshToken();
    if (current != null && current.isNotEmpty) {
      options.data = {...data, 'refresh_token': current};
    }
  }

  Future<_RefreshResult> _refreshOnce() {
    return _inFlightRefresh ??= _refresh().whenComplete(() {
      _inFlightRefresh = null;
    });
  }

  Future<_RefreshResult> _refresh() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _expireSession();
      return const _RefreshRejected();
    }

    try {
      final response = await _refreshDio.post<Object?>(
        refreshPath,
        data: {'refresh_token': refreshToken},
      );
      final body = response.data;
      final data = body is Map && body['data'] is Map ? body['data'] : body;
      final access = data is Map ? data['access_token'] : null;
      final refresh = data is Map ? data['refresh_token'] : null;
      if (access is String &&
          access.isNotEmpty &&
          refresh is String &&
          refresh.isNotEmpty) {
        await _tokenStorage.saveTokens(
          accessToken: access,
          refreshToken: refresh,
        );
        return _RefreshSuccess(access);
      }
      // A 2xx without a token pair is a server bug, not a revoked session.
      return const _RefreshUnavailable(
        ApiException(ApiErrorKind.invalidResponse),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        await _expireSession();
        return const _RefreshRejected();
      }
      return _RefreshUnavailable(ApiException.fromDio(error));
    }
  }

  Future<void> _expireSession() async {
    final hadTokens = await _tokenStorage.hasTokens();
    await _tokenStorage.clearTokens();
    if (hadTokens) onSessionExpired?.call();
  }
}

sealed class _RefreshResult {
  const _RefreshResult();
}

class _RefreshSuccess extends _RefreshResult {
  const _RefreshSuccess(this.accessToken);
  final String accessToken;
}

class _RefreshRejected extends _RefreshResult {
  const _RefreshRejected();
}

class _RefreshUnavailable extends _RefreshResult {
  const _RefreshUnavailable(this.error);
  final ApiException error;
}
