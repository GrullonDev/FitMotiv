import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../lib/core/database/database.dart';
import '../../lib/core/middleware/auth_middleware.dart';
import '../../lib/core/utils/request_helpers.dart';
import '../../routes/api/v1/auth/logout/index.dart' as logout;
import '../../routes/api/v1/nutrition/recipes/index.dart' as recipes;
import '../../routes/api/v1/progress/weight.dart' as weight;
import '../../routes/api/v1/quotes/index.dart' as quotes;
import '../../routes/api/v1/workouts/index.dart' as workouts;
import '../../routes/api/v1/workouts/random.dart' as workouts_random;

class _MockRequestContext extends Mock implements RequestContext {}

class _MockDatabase extends Mock implements Database {}

/// Route handlers throw ApiExceptions; the root errorHandler() turns them
/// into responses (covered in test/core/middleware_test.dart). These tests
/// check that bad input is rejected before any query reaches PostgreSQL.
void main() {
  late _MockDatabase db;

  RequestContext contextFor(Request request) {
    final context = _MockRequestContext();
    when(() => context.request).thenReturn(request);
    when(() => context.read<Database>()).thenReturn(db);
    when(() => context.read<AuthUser>()).thenReturn(
      const AuthUser(
        id: '3f2504e0-4f89-11d3-9a0c-0305e82c3301',
        email: 'a@b.co',
      ),
    );
    return context;
  }

  setUp(() => db = _MockDatabase());

  group('category query parameter with NUL / control chars (B2)', () {
    final routes = <String, Future<Response> Function(RequestContext)>{
      '/api/v1/workouts': workouts.onRequest,
      '/api/v1/workouts/random': workouts_random.onRequest,
      '/api/v1/nutrition/recipes': recipes.onRequest,
      '/api/v1/quotes': quotes.onRequest,
    };

    for (final entry in routes.entries) {
      for (final encoded in ['%00', 'a%00b', '%0A', '%1B']) {
        test('GET ${entry.key}?category=$encoded -> 400, no DB call', () {
          final request = Request.get(
            Uri.parse('http://localhost${entry.key}?category=$encoded'),
          );
          expect(
            () => entry.value(contextFor(request)),
            throwsA(
              isA<BadRequestException>().having(
                (e) => e.message,
                'message',
                'Invalid query parameter: category',
              ),
            ),
          );
          verifyNever(
            () => db.query(any(), parameters: any(named: 'parameters')),
          );
        });
      }
    }
  });

  group('JSON body', () {
    test('invalid UTF-8 body -> 400 (B1)', () async {
      final request = Request.post(
        Uri.parse('http://localhost/api/v1/progress/weight'),
        body: [
          ...utf8.encode('{"weight": 70, "notes": "'),
          0xff,
          0xfe,
          ...utf8.encode('"}'),
        ],
      );
      await expectLater(
        weight.onRequest(contextFor(request)),
        throwsA(
          isA<BadRequestException>().having(
            (e) => e.message,
            'message',
            'Invalid JSON body',
          ),
        ),
      );
    });

    test('Content-Length over the limit -> 413 without reading (N1)', () async {
      final request = Request.post(
        Uri.parse('http://localhost/api/v1/progress/weight'),
        headers: {'content-length': '${maxJsonBodyBytes + 1}'},
        body: Stream<List<int>>.empty(),
      );
      await expectLater(
        weight.onRequest(contextFor(request)),
        throwsA(isA<PayloadTooLargeException>()),
      );
    });

    test(
      'logout with empty refresh_token -> 400, nothing revoked (N5)',
      () async {
        final request = Request.post(
          Uri.parse('http://localhost/api/v1/auth/logout'),
          body: '{"refresh_token": "  "}',
        );
        await expectLater(
          logout.onRequest(contextFor(request)),
          throwsA(isA<BadRequestException>()),
        );
        verifyNever(
          () => db.query(any(), parameters: any(named: 'parameters')),
        );
      },
    );
  });
}
