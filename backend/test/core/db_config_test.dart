import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

import '../../lib/core/config/db_config.dart';
import '../../lib/core/config/env.dart';

const _validSecret = 'test-secret-0123456789-abcdefghijklmnopqrstuvwxyz';

// Shape of a Neon "direct connection" string (fake host and credentials).
const _neonUrl =
    'postgresql://app_owner:s3cr%40t-pa55@ep-cool-name-a1b2c3d4.us-east-2.aws.neon.tech/neondb'
    '?sslmode=require&channel_binding=require';

void main() {
  tearDown(Env.reset);

  group('DbConfig.parseUrl', () {
    test('Neon direct URL: verify-full TLS, decoded credentials', () {
      final c = DbConfig.parseUrl(_neonUrl, source: 'DATABASE_URL_UNPOOLED');
      expect(c.host, 'ep-cool-name-a1b2c3d4.us-east-2.aws.neon.tech');
      expect(c.port, 5432);
      expect(c.database, 'neondb');
      expect(c.username, 'app_owner');
      expect(c.password, 's3cr@t-pa55');
      // sslmode=require is upgraded: the certificate is always verified.
      expect(c.sslMode, SslMode.verifyFull);
      expect(c.source, 'DATABASE_URL_UNPOOLED');
    });

    test('missing sslmode, prefer, verify-ca, verify-full all verify', () {
      for (final mode in [
        '',
        '?sslmode=prefer',
        '?sslmode=verify-ca',
        '?sslmode=VERIFY-FULL',
      ]) {
        final c = DbConfig.parseUrl(
          'postgres://u:p@db.example.com:6543/app$mode',
          source: 'DATABASE_URL',
        );
        expect(c.sslMode, SslMode.verifyFull, reason: mode);
        expect(c.port, 6543);
      }
    });

    test('sslmode=disable is allowed only for loopback hosts', () {
      for (final host in ['localhost', '127.0.0.1', '[::1]']) {
        final c = DbConfig.parseUrl(
          'postgres://u:p@$host:5432/app?sslmode=disable',
          source: 'DATABASE_URL',
        );
        expect(c.sslMode, SslMode.disable, reason: host);
      }
      expect(
        () => DbConfig.parseUrl(
          'postgres://u:p@db.example.com/app?sslmode=disable',
          source: 'DATABASE_URL',
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('only allowed for localhost'),
          ),
        ),
      );
    });

    test('description and errors never contain credentials', () {
      final c = DbConfig.parseUrl(_neonUrl, source: 'DATABASE_URL_UNPOOLED');
      expect(c.description, isNot(contains('s3cr')));
      expect(c.description, isNot(contains('app_owner')));
      expect(c.description, contains('verify-full'));

      const bad = [
        'mysql://u:s3cr3t@h/db',
        'postgres://u:s3cr3t@/db',
        'postgres://u:s3cr3t@h',
        'postgres://u:s3cr3t@h/a/b',
        'postgres://:s3cr3t@h/db',
        'postgres://u:s3cr3t@h/db?sslmode=bogus',
        'postgres://u:s3cr3t@h:99999999/db',
        'postgres://u:s3cr3t@[::1/db',
      ];
      for (final url in bad) {
        expect(
          () => DbConfig.parseUrl(url, source: 'DATABASE_URL'),
          throwsA(
            isA<FormatException>()
                .having((e) => e.message, 'message', isNot(contains('s3cr3t')))
                .having((e) => e.message, 'message', startsWith('DATABASE_URL'))
                .having((e) => e.source, 'source', isNull),
          ),
          reason: url,
        );
      }
    });
  });

  group('DbConfig.parseUrl edge cases', () {
    test('non-loopback IPv6 host with port', () {
      final c = DbConfig.parseUrl(
        'postgres://u:p@[2001:db8::10]:6000/app',
        source: 'DATABASE_URL',
      );
      expect(c.host, '2001:db8::10');
      expect(c.port, 6000);
      expect(c.sslMode, SslMode.verifyFull);
    });

    test('encoded user name, raw colon in password, no password', () {
      final a = DbConfig.parseUrl(
        'postgres://us%40er:pa:ss@h/app',
        source: 'DATABASE_URL',
      );
      expect(a.username, 'us@er');
      expect(a.password, 'pa:ss');
      final b = DbConfig.parseUrl('postgres://u@h/app', source: 'DATABASE_URL');
      expect(b.password, isNull);
    });

    test('database name is decoded exactly once', () {
      expect(
        DbConfig.parseUrl('postgres://u:p@h/my%2525db', source: 'X').database,
        'my%25db',
      );
      expect(
        DbConfig.parseUrl('postgres://u:p@h/my%25db', source: 'X').database,
        'my%db',
      );
    });

    test('explicit port 0 is rejected', () {
      expect(
        () => DbConfig.parseUrl('postgres://u:p@h:0/app', source: 'X'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Env.dbConfig precedence', () {
    test('DATABASE_URL_UNPOOLED wins over DATABASE_URL and DB_*', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DATABASE_URL_UNPOOLED': 'postgres://u:p@direct.example.com/app',
        'DATABASE_URL': 'postgres://u:p@pooler.example.com/app',
        'DB_HOST': 'localhost',
      });
      expect(Env.databaseUrlSource, 'DATABASE_URL_UNPOOLED');
      expect(Env.dbConfig.host, 'direct.example.com');
      expect(Env.dbConfig.sslMode, SslMode.verifyFull);
    });

    test('falls back to DATABASE_URL', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DATABASE_URL_UNPOOLED': '  ',
        'DATABASE_URL': 'postgres://u:p@pooler.example.com/app',
      });
      expect(Env.databaseUrlSource, 'DATABASE_URL');
      expect(Env.dbConfig.host, 'pooler.example.com');
    });

    test('without a URL, local DB_* settings are used without TLS', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DB_HOST': '127.0.0.1',
        'DB_PORT': '55432',
        'DB_NAME': 'fit',
        'DB_USER': 'fit_user',
        'DB_PASSWORD': 'pw',
      });
      final c = Env.dbConfig;
      expect(Env.databaseUrlSource, isNull);
      expect(c.source, 'DB_*');
      expect(c.host, '127.0.0.1');
      expect(c.port, 55432);
      expect(c.database, 'fit');
      expect(c.username, 'fit_user');
      expect(c.password, 'pw');
      expect(c.sslMode, SslMode.disable);
    });

    test('an invalid URL is a startup configuration error', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DATABASE_URL_UNPOOLED': 'https://u:s3cr3t@example.com/app',
      });
      expect(
        Env.validate,
        throwsA(
          isA<ConfigException>()
              .having(
                (e) => e.errors.single,
                'error',
                contains('DATABASE_URL_UNPOOLED'),
              )
              .having((e) => e.toString(), 'text', isNot(contains('s3cr3t'))),
        ),
      );
      expect(() => Env.dbConfig, throwsA(isA<ConfigException>()));
    });

    test('a valid URL passes validation', () {
      Env.loadFromMap({
        'JWT_SECRET': _validSecret,
        'DATABASE_URL_UNPOOLED': _neonUrl,
      });
      expect(Env.configurationErrors(), isEmpty);
    });
  });
}
