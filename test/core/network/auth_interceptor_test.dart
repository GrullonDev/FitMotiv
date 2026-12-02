import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/network/auth_interceptor.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

void main() {
  late InMemoryTokenStorage storage;
  late FakeHttpAdapter api;
  late FakeHttpAdapter refreshApi;
  late Dio dio;
  late int expiredCalls;

  void build() {
    dio = fakeDio(api);
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: storage,
        dio: dio,
        refreshDio: fakeDio(refreshApi),
        onSessionExpired: () => expiredCalls++,
      ),
    );
  }

  String? auth(RequestOptions o) => o.headers['Authorization'] as String?;

  setUp(() {
    storage = InMemoryTokenStorage(accessToken: 'old', refreshToken: 'r1');
    expiredCalls = 0;
    refreshApi = FakeHttpAdapter(
      (_) async => ok({'access_token': 'new', 'refresh_token': 'r2'}),
    );
    api = FakeHttpAdapter((o) async {
      return auth(o) == 'Bearer new'
          ? ok({'id': 'u1'})
          : failure(401, 'expired');
    });
    build();
  });

  test(
    'attaches the access token, but not to login/register/refresh',
    () async {
      api.handler = (_) async => ok({});
      await dio.get('/api/v1/users/me');
      await dio.post('/api/v1/auth/login');
      await dio.post('/api/v1/auth/register');

      expect(auth(api.requests[0]), 'Bearer old');
      expect(auth(api.requests[1]), isNull);
      expect(auth(api.requests[2]), isNull);
    },
  );

  test('401 refreshes once with a separate client and retries', () async {
    final response = await dio.get('/api/v1/users/me');

    expect(response.statusCode, 200);
    expect(refreshApi.requests, hasLength(1));
    expect(refreshApi.requests.single.path, '/api/v1/auth/refresh');
    expect(refreshApi.requests.single.data, {'refresh_token': 'r1'});
    expect(auth(refreshApi.requests.single), isNull);
    expect(api.sentAuth, ['Bearer old', 'Bearer new']);
    expect(storage.accessToken, 'new');
    expect(storage.refreshToken, 'r2');
    expect(expiredCalls, 0);
  });

  test('concurrent 401s share a single refresh', () async {
    final gate = Completer<void>();
    refreshApi.handler = (_) async {
      await gate.future;
      return ok({'access_token': 'new', 'refresh_token': 'r2'});
    };

    final futures = [
      dio.get('/api/v1/progress/weight'),
      dio.get('/api/v1/progress/goals'),
      dio.get('/api/v1/progress/sessions'),
    ];
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    final responses = await Future.wait(futures);

    expect(responses.map((r) => r.statusCode), [200, 200, 200]);
    expect(refreshApi.requests, hasLength(1));
  });

  test('rejected refresh clears tokens, notifies, and does not loop', () async {
    refreshApi.handler = (_) async => failure(401, 'Invalid refresh token');

    await expectLater(
      dio.get('/api/v1/users/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
    expect(refreshApi.requests, hasLength(1));
    expect(api.requests, hasLength(1));
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
    expect(expiredCalls, 1);
  });

  test(
    'a retried request that fails with 401 again is not refreshed twice',
    () async {
      api.handler = (_) async => failure(401, 'still invalid');

      await expectLater(
        dio.get('/api/v1/users/me'),
        throwsA(isA<DioException>()),
      );
      expect(refreshApi.requests, hasLength(1));
      expect(api.requests, hasLength(2));
      expect(expiredCalls, 1);
      expect(storage.accessToken, isNull);
    },
  );

  test(
    'missing refresh token ends the session without calling refresh',
    () async {
      storage.refreshToken = null;

      await expectLater(
        dio.get('/api/v1/users/me'),
        throwsA(isA<DioException>()),
      );
      expect(refreshApi.requests, isEmpty);
      expect(expiredCalls, 1);
    },
  );

  test(
    'network failure during refresh keeps tokens and reports network',
    () async {
      refreshApi.handler = connectionError;

      try {
        await dio.get('/api/v1/users/me');
        fail('expected an error');
      } on DioException catch (e) {
        expect(ApiException.fromDio(e).kind, ApiErrorKind.network);
      }
      expect(storage.accessToken, 'old');
      expect(storage.refreshToken, 'r1');
      expect(expiredCalls, 0);
    },
  );

  group('refresh failures that are not a rejection keep the session', () {
    Future<ApiException> failingCall() async {
      try {
        await dio.get('/api/v1/users/me');
      } on DioException catch (e) {
        return ApiException.fromDio(e);
      }
      throw StateError('expected an error');
    }

    test('5xx -> server error, tokens kept, no expiry notice', () async {
      refreshApi.handler = (_) async => failure(503, 'unavailable');
      expect((await failingCall()).kind, ApiErrorKind.server);
      expect(storage.refreshToken, 'r1');
      expect(expiredCalls, 0);
    });

    test('429 -> rate limited, tokens kept', () async {
      refreshApi.handler = (_) async => failure(429, 'slow down');
      expect((await failingCall()).kind, ApiErrorKind.rateLimited);
      expect(storage.accessToken, 'old');
      expect(expiredCalls, 0);
    });

    test('2xx without a token pair -> invalid response, tokens kept', () async {
      refreshApi.handler = (_) async => ok({'access_token': 'only'});
      expect((await failingCall()).kind, ApiErrorKind.invalidResponse);
      expect(storage.refreshToken, 'r1');
      expect(expiredCalls, 0);
    });

    test('403 from refresh ends the session', () async {
      refreshApi.handler = (_) async => failure(403, 'forbidden');
      expect((await failingCall()).kind, ApiErrorKind.unauthorized);
      expect(storage.refreshToken, isNull);
      expect(expiredCalls, 1);
    });
  });

  test('401 after tokens were already cleared does not notify again', () async {
    storage
      ..accessToken = null
      ..refreshToken = null;
    api.handler = (_) async => failure(401, 'no token');

    await expectLater(
      dio.get('/api/v1/users/me'),
      throwsA(isA<DioException>()),
    );
    expect(expiredCalls, 0);
    expect(refreshApi.requests, isEmpty);
  });

  test('login 401 is passed through without refreshing', () async {
    api.handler = (_) async => failure(401, 'Invalid email or password');

    await expectLater(
      dio.post('/api/v1/auth/login'),
      throwsA(isA<DioException>()),
    );
    expect(refreshApi.requests, isEmpty);
    expect(storage.accessToken, 'old');
    expect(expiredCalls, 0);
  });

  test('logout retried after a refresh revokes the rotated token', () async {
    await dio.post('/api/v1/auth/logout', data: {'refresh_token': 'r1'});

    expect(api.sentAuth, ['Bearer old', 'Bearer new']);
    expect(api.requests.last.data, {'refresh_token': 'r2'});
  });

  test('non-401 errors are not retried', () async {
    api.handler = (_) async => failure(500, 'boom');

    await expectLater(
      dio.get('/api/v1/users/me'),
      throwsA(isA<DioException>()),
    );
    expect(refreshApi.requests, isEmpty);
    expect(api.requests, hasLength(1));
  });
}
