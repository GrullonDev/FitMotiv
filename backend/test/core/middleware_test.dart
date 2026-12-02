import 'dart:async';
import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../lib/core/config/env.dart';
import '../../lib/core/middleware/auth_middleware.dart';
import '../../lib/core/middleware/error_handler.dart';
import '../../lib/core/utils/jwt_service.dart';
import '../../lib/core/utils/request_helpers.dart';

class _MockRequestContext extends Mock implements RequestContext {}

const _secret = 'test-secret-0123456789-abcdefghijklmnopqrstuvwxyz';

RequestContext _context({Map<String, String> headers = const {}}) {
  final context = _MockRequestContext();
  when(() => context.request).thenReturn(
    Request.get(Uri.parse('http://localhost/api/v1/x'), headers: headers),
  );
  return context;
}

Future<Map<String, dynamic>> _json(Response r) async =>
    jsonDecode(await r.body()) as Map<String, dynamic>;

void main() {
  setUpAll(() {
    registerFallbackValue(() => const AuthUser(id: '', email: ''));
  });
  setUp(() => Env.loadFromMap({'JWT_SECRET': _secret}));
  tearDown(Env.reset);

  group('errorHandler', () {
    Future<Response> run(Object error) {
      final handler = errorHandler()(
        (_) => Error.throwWithStackTrace(error, StackTrace.current),
      );
      return Future.value(handler(_context()));
    }

    test('BadRequestException -> 400 envelope', () async {
      final res = await run(BadRequestException('Invalid JSON body'));
      expect(res.statusCode, 400);
      final body = await _json(res);
      expect(body['success'], isFalse);
      expect(body['message'], 'Invalid JSON body');
    });

    test('ConflictException -> 409', () async {
      final res = await run(
        const ConflictException('Username is already taken'),
      );
      expect(res.statusCode, 409);
    });

    test('ConfigException -> 503', () async {
      final res = await run(ConfigException(['x']));
      expect(res.statusCode, 503);
    });

    test('TimeoutException -> 503 (retryable)', () async {
      final res = await run(TimeoutException('pool'));
      expect(res.statusCode, 503);
      expect((await _json(res))['message'], 'Service temporarily unavailable');
    });

    test('unexpected error -> generic 500 without leaking details', () async {
      final res = await run(StateError('password=secret leaked?'));
      expect(res.statusCode, 500);
      final body = await _json(res);
      expect(body['message'], 'Internal server error');
      expect(jsonEncode(body), isNot(contains('secret')));
    });
  });

  group('authMiddleware', () {
    Handler wrapped() =>
        authMiddleware()((ctx) => Response(body: ctx.read<AuthUser>().id));

    test('missing header -> 401', () async {
      final res = await wrapped()(_context());
      expect(res.statusCode, 401);
    });

    test('garbage token -> 401', () async {
      final res = await wrapped()(
        _context(headers: {'authorization': 'Bearer abc.def.ghi'}),
      );
      expect(res.statusCode, 401);
    });

    test('refresh token is rejected as bearer token', () async {
      final refresh = JwtService.generateRefreshToken('user-1');
      final res = await wrapped()(
        _context(headers: {'authorization': 'Bearer $refresh'}),
      );
      expect(res.statusCode, 401);
      expect((await _json(res))['message'], 'Invalid token type');
    });

    test('token signed with another secret -> 401', () async {
      final token = JwtService.generateAccessToken('user-1', 'a@b.co');
      Env.loadFromMap({'JWT_SECRET': '${_secret}_rotated'});
      final res = await wrapped()(
        _context(headers: {'authorization': 'Bearer $token'}),
      );
      expect(res.statusCode, 401);
    });

    test('valid access token provides AuthUser', () async {
      final token = JwtService.generateAccessToken('user-1', 'a@b.co');
      final context = _context(headers: {'authorization': 'Bearer $token'});
      final provided = _MockRequestContext();
      AuthUser? captured;
      when(() => context.provide<AuthUser>(any())).thenAnswer((inv) {
        final create = inv.positionalArguments.first as AuthUser Function();
        captured = create();
        when(() => provided.read<AuthUser>()).thenReturn(captured!);
        return provided;
      });

      final res = await wrapped()(context);
      expect(res.statusCode, 200);
      expect(await res.body(), 'user-1');
      expect(captured?.email, 'a@b.co');
    });
  });

  group('JwtService', () {
    test('tokens issued back-to-back are unique (jti)', () {
      final a = JwtService.generateRefreshToken('u');
      final b = JwtService.generateRefreshToken('u');
      expect(a, isNot(b));
      expect(JwtService.verifyToken(a)?['type'], 'refresh');
    });
  });
}
