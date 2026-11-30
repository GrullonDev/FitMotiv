import 'dart:io';

import 'package:test/test.dart';

import '../../lib/core/config/env.dart';
import '../../lib/server_init.dart';

const _validSecret = 'test-secret-0123456789-abcdefghijklmnopqrstuvwxyz';

void main() {
  tearDown(Env.reset);

  group('Env.validate (JWT_SECRET)', () {
    test('missing JWT_SECRET blocks startup', () {
      Env.loadFromMap({});
      expect(Env.jwtSecret, isEmpty);
      expect(
        Env.validate,
        throwsA(
          isA<ConfigException>().having(
            (e) => e.errors.single,
            'error',
            contains('JWT_SECRET is not set'),
          ),
        ),
      );
    });

    test('empty / whitespace JWT_SECRET is treated as missing', () {
      Env.loadFromMap({'JWT_SECRET': '   '});
      expect(Env.validate, throwsA(isA<ConfigException>()));
    });

    test('placeholder secret is rejected', () {
      Env.loadFromMap({'JWT_SECRET': Env.insecureDefaultJwtSecret});
      expect(
        Env.validate,
        throwsA(
          isA<ConfigException>().having(
            (e) => e.errors.single,
            'error',
            contains('placeholder'),
          ),
        ),
      );
    });

    test('short secret is rejected', () {
      Env.loadFromMap({'JWT_SECRET': 'x' * (Env.minJwtSecretLength - 1)});
      expect(Env.validate, throwsA(isA<ConfigException>()));
    });

    test('strong secret passes', () {
      Env.loadFromMap({'JWT_SECRET': _validSecret});
      expect(Env.validate, returnsNormally);
      expect(Env.configurationErrors(), isEmpty);
    });
  });

  group('Env values', () {
    test('defaults match docker-compose', () {
      Env.loadFromMap({'JWT_SECRET': _validSecret});
      expect(Env.dbHost, 'localhost');
      expect(Env.dbPort, 5432);
      expect(Env.dbName, 'fitmotiv');
      expect(Env.dbUser, 'fitmotiv_user');
      expect(Env.dbPassword, 'fitmotiv_dev_password');
      expect(Env.portOverride, isNull);
      expect(Env.hostOverride, isNull);
      expect(Env.dbPoolSize, 10);
      expect(Env.accessTokenExpiryMinutes, 15);
    });

    test('empty values fall back to defaults (copied .env.example)', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DB_PASSWORD': '',
        'PORT': '',
      });
      expect(Env.dbPassword, 'fitmotiv_dev_password');
      expect(Env.portOverride, isNull);
      expect(Env.validate, returnsNormally);
    });

    test('invalid integers are reported', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'PORT': 'abc',
        'DB_PORT': '70000',
        'DB_POOL_SIZE': '0',
        'ACCESS_TOKEN_EXPIRY_MINUTES': '-5',
      });
      final errors = Env.configurationErrors();
      expect(errors, hasLength(4));
      expect(errors.join('\n'), allOf(contains('PORT'), contains('DB_PORT')));
    });

    test('HOST / PORT overrides', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'HOST': '127.0.0.1',
        'PORT': '18081',
      });
      expect(Env.hostOverride?.address, '127.0.0.1');
      expect(Env.portOverride, 18081);
      expect(Env.validate, returnsNormally);

      Env.loadFromMap({'JWT_SECRET': _validSecret, 'HOST': 'localhost'});
      expect(Env.hostOverride, InternetAddress.loopbackIPv4);
      Env.loadFromMap({'JWT_SECRET': _validSecret, 'HOST': '::'});
      expect(Env.hostOverride?.type, InternetAddressType.IPv6);
    });

    test('invalid HOST blocks startup', () {
      Env.loadFromMap({'JWT_SECRET': _validSecret, 'HOST': 'my-host.example'});
      expect(Env.hostOverride, isNull);
      expect(
        Env.validate,
        throwsA(
          isA<ConfigException>().having(
            (e) => e.errors.single,
            'error',
            contains('HOST must be'),
          ),
        ),
      );
    });

    test('getBool parses true/1', () {
      Env.loadFromMap({'A': 'TRUE', 'B': '1', 'C': 'no'});
      expect(Env.getBool('A'), isTrue);
      expect(Env.getBool('B'), isTrue);
      expect(Env.getBool('C'), isFalse);
      expect(Env.getBool('MISSING', defaultValue: true), isTrue);
    });
  });

  group('ensureInitialized', () {
    test(
      'fails with ConfigException before touching the DB, and retries',
      () async {
        Env.loadFromMap({});
        // Concurrent callers share one attempt and all see the error.
        final results = await Future.wait([
          ensureInitialized().then<Object?>(
            (_) => null,
            onError: (Object e) => e,
          ),
          ensureInitialized().then<Object?>(
            (_) => null,
            onError: (Object e) => e,
          ),
        ]);
        expect(results, everyElement(isA<ConfigException>()));
        expect(isServerInitialized, isFalse);

        // A later call retries (still failing because config is still bad).
        await expectLater(ensureInitialized(), throwsA(isA<ConfigException>()));
      },
    );
  });
}
