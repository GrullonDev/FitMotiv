import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:fit_motiv/features/auth/data/auth_api_datasource.dart';
import 'package:fit_motiv/features/auth/data/auth_repository_impl.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

void main() {
  late InMemoryTokenStorage storage;
  late FakeHttpAdapter api;
  late AuthRepositoryImpl repository;

  setUp(() {
    storage = InMemoryTokenStorage();
    api = FakeHttpAdapter((_) async => ok({}));
    repository = AuthRepositoryImpl(
      datasource: AuthApiDatasource(ApiClient(fakeDio(api))),
      tokenStorage: storage,
    );
  });

  group('validateSession', () {
    test('without tokens is unauthenticated and makes no request', () async {
      final result = await repository.validateSession();

      expect(result.status, SessionStatus.unauthenticated);
      expect(api.requests, isEmpty);
    });

    test('calls GET /api/v1/users/me and returns the profile', () async {
      storage.accessToken = 'a';
      storage.refreshToken = 'r';
      api.handler = (_) async =>
          ok({'id': 'u1', 'email': 'ana@example.com', 'full_name': 'Ana'});

      final result = await repository.validateSession();

      expect(api.requests.single.path, '/api/v1/users/me');
      expect(result.status, SessionStatus.authenticated);
      expect(result.profile?.fullName, 'Ana');
      expect(storage.accessToken, 'a');
    });

    test('a rejected session clears the stored tokens', () async {
      storage.accessToken = 'a';
      storage.refreshToken = 'r';
      api.handler = (_) async => failure(401, 'Invalid token');

      final result = await repository.validateSession();

      expect(result.status, SessionStatus.unauthenticated);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    });

    test('an unreachable API keeps the tokens', () async {
      storage.accessToken = 'a';
      storage.refreshToken = 'r';
      api.handler = connectionError;

      final result = await repository.validateSession();

      expect(result.status, SessionStatus.unreachable);
      expect(result.error?.kind, ApiErrorKind.network);
      expect(storage.accessToken, 'a');
    });

    test('a server error is reported as unreachable, not logged out', () async {
      storage.accessToken = 'a';
      storage.refreshToken = 'r';
      api.handler = (_) async => failure(500, 'boom');

      final result = await repository.validateSession();

      expect(result.status, SessionStatus.unreachable);
      expect(result.error?.kind, ApiErrorKind.server);
      expect(storage.refreshToken, 'r');
    });
  });

  test('login stores both tokens and loads the profile', () async {
    api.handler = (o) async => o.path.endsWith('/login')
        ? ok({'access_token': 'a', 'refresh_token': 'r'})
        : ok({'id': 'u1', 'email': 'ana@example.com'});

    final profile = await repository.login(
      email: 'ana@example.com',
      password: 'Secret123',
    );

    expect(profile.email, 'ana@example.com');
    expect(storage.accessToken, 'a');
    expect(storage.refreshToken, 'r');
    expect(api.requests.first.data, {
      'email': 'ana@example.com',
      'password': 'Secret123',
    });
  });

  test('login without tokens in the response is an error', () async {
    api.handler = (_) async => ok({'access_token': 'a'});

    await expectLater(
      repository.login(email: 'a@b.co', password: 'x'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.invalidResponse,
        ),
      ),
    );
    expect(storage.accessToken, isNull);
  });

  test('register returns the message and never stores a password', () async {
    api.handler = (_) async =>
        ok({'message': 'Registration successful'}, status: 201);

    final message = await repository.register(
      email: 'a@b.co',
      password: 'Secret123',
      fullName: 'Ana',
    );

    expect(message, 'Registration successful');
    expect(storage.accessToken, isNull);
  });

  test('logout clears tokens even when the API call fails', () async {
    storage.accessToken = 'a';
    storage.refreshToken = 'r';
    api.handler = (_) async => failure(500, 'boom');

    await repository.logout();

    expect(api.requests.single.path, '/api/v1/auth/logout');
    expect(api.requests.single.data, {'refresh_token': 'r'});
    expect(storage.accessToken, isNull);
    expect(storage.refreshToken, isNull);
  });
}
