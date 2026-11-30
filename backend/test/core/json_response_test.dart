import 'dart:convert';

import 'package:test/test.dart';

import '../../lib/core/utils/json_response.dart';
import '../../lib/core/utils/request_helpers.dart';

void main() {
  test('jsonOk wraps data', () async {
    final res = jsonOk({'a': 1});
    expect(res.statusCode, 200);
    expect(jsonDecode(await res.body()), {
      'success': true,
      'data': {'a': 1},
    });
  });

  test('jsonError has top-level message and error.message', () async {
    final res = jsonError(
      'Bad',
      fieldErrors: {
        'f': ['Bad'],
      },
    );
    expect(res.statusCode, 400);
    expect(jsonDecode(await res.body()), {
      'success': false,
      'message': 'Bad',
      'error': {'message': 'Bad'},
      'errors': {
        'f': ['Bad'],
      },
    });
  });

  group('jsonPaginated', () {
    const p = Pagination(limit: 2, offset: 4);

    test('extra row -> has_more true and is dropped', () async {
      final rows = [
        {'id': 1},
        {'id': 2},
        {'id': 3},
      ];
      final body = jsonDecode(await jsonPaginated(rows, p).body()) as Map;
      expect(body['success'], isTrue);
      expect(body['data'], [
        {'id': 1},
        {'id': 2},
      ]);
      expect(body['pagination'], {
        'limit': 2,
        'offset': 4,
        'count': 2,
        'has_more': true,
      });
    });

    test('last page -> has_more false; data is still a bare list', () async {
      final body =
          jsonDecode(
                await jsonPaginated([
                  {'id': 1},
                ], p).body(),
              )
              as Map;
      expect(body['data'], isA<List<dynamic>>());
      final pagination = body['pagination'] as Map<String, dynamic>;
      expect(pagination['has_more'], isFalse);
      expect(pagination['count'], 1);
    });
  });
}
