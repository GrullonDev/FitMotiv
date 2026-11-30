import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../lib/core/utils/request_helpers.dart';

Matcher _badRequest([String? message]) => throwsA(
  isA<BadRequestException>()
      .having((e) => e.statusCode, 'statusCode', HttpStatus.badRequest)
      .having(
        (e) => e.message,
        'message',
        message == null ? anything : contains(message),
      ),
);

void main() {
  group('decodeJsonObject (parseJsonBody)', () {
    test('empty and whitespace bodies are an empty object', () {
      expect(decodeJsonObject(''), isEmpty);
      expect(decodeJsonObject('  \n'), isEmpty);
    });

    test('valid object is returned', () {
      expect(decodeJsonObject('{"a":1,"b":"x"}'), {'a': 1, 'b': 'x'});
    });

    test('malformed JSON -> 400', () {
      expect(() => decodeJsonObject('{"a":'), _badRequest('Invalid JSON'));
      expect(() => decodeJsonObject('not json'), _badRequest('Invalid JSON'));
    });

    test('non-object JSON -> 400 (not a TypeError/500)', () {
      expect(() => decodeJsonObject('[1,2]'), _badRequest('JSON object'));
      expect(() => decodeJsonObject('"str"'), _badRequest('JSON object'));
      expect(() => decodeJsonObject('null'), _badRequest('JSON object'));
      expect(() => decodeJsonObject('42'), _badRequest('JSON object'));
    });

    test('oversized body -> 413', () {
      final big = '{"a":"${'x' * maxJsonBodyBytes}"}';
      expect(
        () => decodeJsonObject(big),
        throwsA(
          isA<PayloadTooLargeException>().having(
            (e) => e.statusCode,
            'statusCode',
            HttpStatus.requestEntityTooLarge,
          ),
        ),
      );
    });
  });

  group('decodeJsonBytes / readBodyBytes (B1, N1)', () {
    test('invalid UTF-8 -> 400 Invalid JSON body (not 500)', () {
      final bytes = [
        ...utf8.encode('{"weight": 70, "notes": "'),
        0xff,
        0xfe,
        ...utf8.encode('"}'),
      ];
      expect(() => decodeJsonBytes(bytes), _badRequest('Invalid JSON body'));
    });

    test('valid UTF-8 (multi-byte) decodes', () {
      expect(decodeJsonBytes(utf8.encode('{"n":"café 💪"}')), {'n': 'café 💪'});
      expect(decodeJsonBytes(const []), isEmpty);
    });

    test('stream is cut off as soon as the cap is exceeded', () async {
      var chunksRead = 0;
      Stream<List<int>> chunks() async* {
        for (var i = 0; i < 1000; i++) {
          chunksRead++;
          yield List.filled(1024, 0x20);
        }
      }

      await expectLater(
        readBodyBytes(chunks(), maxBytes: 4096),
        throwsA(isA<PayloadTooLargeException>()),
      );
      expect(chunksRead, lessThan(10));
    });

    test('stream under the cap is collected', () async {
      final bytes = await readBodyBytes(
        Stream.fromIterable([
          utf8.encode('{"a"'),
          utf8.encode(':1}'),
        ]),
      );
      expect(decodeJsonBytes(bytes), {'a': 1});
    });
  });

  group('readQueryString (B2)', () {
    test('absent / blank -> null, value trimmed', () {
      expect(readQueryString({}, 'category'), isNull);
      expect(readQueryString({'category': '  '}, 'category'), isNull);
      expect(readQueryString({'category': ' Yoga '}, 'category'), 'Yoga');
      expect(
        readQueryString({'category': 'Alta Proteína'}, 'category'),
        'Alta Proteína',
      );
    });

    test('NUL and other control characters -> 400', () {
      for (final bad in [
        '\x00',
        'a\x00b',
        'x\ny',
        'tab\t',
        '\x1b[31m',
        '\x7f',
      ]) {
        expect(
          () => readQueryString({'category': bad}, 'category'),
          _badRequest('Invalid query parameter: category'),
          reason: bad.codeUnits.toString(),
        );
      }
    });

    test('too long -> 400', () {
      expect(
        () => readQueryString({'category': 'x' * 101}, 'category'),
        _badRequest('at most 100'),
      );
    });
  });

  group('typed readers', () {
    final body = <String, dynamic>{
      's': '  hi <b>there</b> ',
      'i': 3,
      'iDouble': 3.0,
      'frac': 3.5,
      'd': 2,
      'b': true,
      'str': 'abc',
      'date': '2026-01-02T03:04:05Z',
      'nul': null,
    };

    test('readString sanitizes and types', () {
      expect(readString(body, 's'), 'hi there');
      expect(readString(body, 'missing'), isNull);
      expect(readString(body, 'nul'), isNull);
      expect(() => readString(body, 'i'), _badRequest('must be a string'));
      expect(
        () => readString(body, 'str', maxLength: 2),
        _badRequest('at most 2'),
      );
    });

    test('readRequiredString', () {
      expect(readRequiredString(body, 'str'), 'abc');
      expect(
        () => readRequiredString(body, 'missing', label: 'Title'),
        _badRequest('Title is required'),
      );
      expect(
        () => readRequiredString({'t': '   '}, 't'),
        _badRequest('is required'),
      );
    });

    test('readInt accepts integral numbers only', () {
      expect(readInt(body, 'i'), 3);
      expect(readInt(body, 'iDouble'), 3);
      expect(() => readInt(body, 'frac'), _badRequest('integer'));
      expect(() => readInt(body, 'str'), _badRequest('integer'));
      expect(() => readInt(body, 'i', max: 2), _badRequest('<= 2'));
      expect(() => readInt(body, 'i', min: 4), _badRequest('>= 4'));
    });

    test('readDouble / readBool / readDateTime', () {
      expect(readDouble(body, 'd'), 2.0);
      expect(() => readDouble(body, 'str'), _badRequest('number'));
      expect(readBool(body, 'b'), isTrue);
      expect(() => readBool(body, 'i'), _badRequest('boolean'));
      expect(readDateTime(body, 'date'), DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(() => readDateTime(body, 'str'), _badRequest('ISO-8601'));
      expect(() => readDateTime(body, 'i'), _badRequest('ISO-8601'));
    });

    test('field errors are attached for the client', () {
      try {
        readInt(body, 'str');
        fail('should throw');
      } on BadRequestException catch (e) {
        expect(e.fieldErrors, {
          'str': ['str must be an integer'],
        });
      }
    });
  });

  group('sanitize', () {
    test('trims, strips tags and control characters', () {
      expect(sanitize('  hello  '), 'hello');
      expect(sanitize('<script>alert(1)</script>x'), 'alert(1)x');
      expect(sanitize('a\x00b\x07c'), 'abc');
    });

    test('keeps normal text, newlines and comparison signs', () {
      expect(sanitize('line1\nline2\tend'), 'line1\nline2\tend');
      expect(sanitize('5 < 10 and 10 > 5'), '5 < 10 and 10 > 5');
      expect(sanitize('Ñandú café 💪'), 'Ñandú café 💪');
    });
  });

  group('Pagination.fromQuery', () {
    test('defaults', () {
      final p = Pagination.fromQuery({});
      expect(p.limit, Pagination.defaultLimit);
      expect(p.offset, 0);
      expect(p.fetchLimit, Pagination.defaultLimit + 1);
    });

    test('clamps out-of-range values', () {
      expect(Pagination.fromQuery({'limit': '0'}).limit, 1);
      expect(Pagination.fromQuery({'limit': '-7'}).limit, 1);
      expect(
        Pagination.fromQuery({'limit': '1000'}).limit,
        Pagination.maxLimit,
      );
      expect(Pagination.fromQuery({'offset': '-3'}).offset, 0);
      final p = Pagination.fromQuery({'limit': ' 10 ', 'offset': '20'});
      expect([p.limit, p.offset], [10, 20]);
    });

    test('empty value uses default', () {
      expect(
        Pagination.fromQuery({'limit': ''}).limit,
        Pagination.defaultLimit,
      );
    });

    test('non-integer -> 400', () {
      expect(
        () => Pagination.fromQuery({'limit': 'abc'}),
        _badRequest('limit'),
      );
      expect(
        () => Pagination.fromQuery({'offset': '1.5'}),
        _badRequest('offset'),
      );
      expect(
        () => Pagination.fromQuery({'limit': '99999999999999999999999'}),
        _badRequest('limit'),
      );
    });
  });

  group('validators', () {
    test('validateEmail', () {
      expect(validateEmail('user@example.com'), isNull);
      expect(validateEmail(null), 'Email is required');
      expect(validateEmail('nope'), 'Invalid email format');
      expect(validateEmail('${'a' * 250}@x.com'), 'Invalid email format');
    });

    test('validatePassword', () {
      expect(validatePassword('Passw0rd'), isNull);
      expect(validatePassword('short1A'), contains('at least 8'));
      expect(validatePassword('alllower1'), contains('uppercase'));
      expect(validatePassword('ALLUPPER1'), contains('lowercase'));
      expect(validatePassword('NoDigitsHere'), contains('digit'));
      expect(validatePassword('Aa1${'x' * 200}'), contains('at most 128'));
    });

    test('isValidUuid', () {
      expect(isValidUuid('3f2504e0-4f89-11d3-9a0c-0305e82c3301'), isTrue);
      expect(isValidUuid('not-a-uuid'), isFalse);
      expect(isValidUuid("1' OR '1'='1"), isFalse);
    });
  });
}
