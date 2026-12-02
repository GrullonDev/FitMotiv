import 'dart:io';

import 'package:dotenv/dotenv.dart';
import 'package:meta/meta.dart';
import 'package:postgres/postgres.dart' show SslMode;

import 'db_config.dart';

/// Thrown when the server configuration is invalid. Startup must abort.
class ConfigException implements Exception {
  ConfigException(this.errors);

  final List<String> errors;

  @override
  String toString() =>
      'Invalid server configuration:\n- ${errors.join('\n- ')}';
}

/// Server configuration.
///
/// Values are resolved in this order: process environment, then the `.env`
/// file in the working directory, then the documented default. Empty values
/// are treated as unset.
class Env {
  Env._();

  /// Placeholder secret that older versions shipped as a default. It is
  /// rejected by [validate].
  static const insecureDefaultJwtSecret = 'change-me-in-production';

  /// Minimum accepted JWT_SECRET length (HS256 key, 256 bits).
  static const minJwtSecretLength = 32;

  static String? Function(String key) _lookup = _emptyLookup;
  static bool _initialized = false;

  static String? _emptyLookup(String key) => null;

  /// Loads the process environment and (if present) the `.env` file.
  static void load({String envFilePath = '.env'}) {
    if (_initialized) return;
    DotEnv? dotEnv;
    if (File(envFilePath).existsSync()) {
      dotEnv = DotEnv(quiet: true)..load([envFilePath]);
    }
    final platform = Platform.environment;
    // Process environment wins over the .env file.
    _lookup = (key) => platform[key] ?? dotEnv?[key];
    _initialized = true;
  }

  /// Replaces all configuration values. Intended for tests only.
  @visibleForTesting
  static void loadFromMap(Map<String, String> values) {
    final copy = Map<String, String>.unmodifiable(values);
    _lookup = (key) => copy[key];
    _initialized = true;
  }

  /// Forgets loaded values so the next access calls [load] again.
  @visibleForTesting
  static void reset() {
    _lookup = _emptyLookup;
    _initialized = false;
  }

  static String? _raw(String key) {
    if (!_initialized) load();
    final value = _lookup(key);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  static String get(String key, {String defaultValue = ''}) {
    return _raw(key) ?? defaultValue;
  }

  static int getInt(String key, {int defaultValue = 0}) {
    final raw = _raw(key);
    if (raw == null) return defaultValue;
    return int.tryParse(raw) ?? defaultValue;
  }

  static bool getBool(String key, {bool defaultValue = false}) {
    final raw = _raw(key)?.toLowerCase();
    if (raw == null) return defaultValue;
    return raw == 'true' || raw == '1';
  }

  // Database (defaults match backend/docker-compose.yml)
  static String get dbHost => get('DB_HOST', defaultValue: 'localhost');
  static int get dbPort => getInt('DB_PORT', defaultValue: 5432);
  static String get dbName => get('DB_NAME', defaultValue: 'fitmotiv');
  static String get dbUser => get('DB_USER', defaultValue: 'fitmotiv_user');
  static String get dbPassword =>
      get('DB_PASSWORD', defaultValue: 'fitmotiv_dev_password');
  static int get dbPoolSize => getInt('DB_POOL_SIZE', defaultValue: 10);

  /// Connection URL variables, in order of precedence. The direct
  /// (unpooled) URL wins: the server keeps a session-level pool and runs
  /// startup migrations, which need a direct connection, not a pooler.
  static const databaseUrlKeys = ['DATABASE_URL_UNPOOLED', 'DATABASE_URL'];

  /// The first set variable of [databaseUrlKeys], or null (use `DB_*`).
  static String? get databaseUrlSource {
    for (final key in databaseUrlKeys) {
      if (_raw(key) != null) return key;
    }
    return null;
  }

  /// Database connection settings: from [databaseUrlSource] when set
  /// (TLS verify-full, see [DbConfig.parseUrl]), otherwise from the local
  /// `DB_*` variables without TLS. Throws [ConfigException] for an invalid
  /// URL; the message never contains the URL.
  static DbConfig get dbConfig {
    final source = databaseUrlSource;
    if (source != null) {
      try {
        return DbConfig.parseUrl(_raw(source)!, source: source);
      } on FormatException catch (e) {
        throw ConfigException([e.message]);
      }
    }
    return DbConfig(
      host: dbHost,
      port: dbPort,
      database: dbName,
      username: dbUser,
      password: dbPassword,
      sslMode: SslMode.disable,
      source: 'DB_*',
    );
  }

  // JWT — no default: a missing secret is a startup error (see [validate]).
  static String get jwtSecret => get('JWT_SECRET');
  static int get accessTokenExpiryMinutes =>
      getInt('ACCESS_TOKEN_EXPIRY_MINUTES', defaultValue: 15);
  static int get refreshTokenExpiryDays =>
      getInt('REFRESH_TOKEN_EXPIRY_DAYS', defaultValue: 30);

  // Server
  // Server bind address/port. dart_frog's generated server picks its own
  // values (build: all interfaces, dual-stack, port $PORT from the process
  // environment or 8080; dev: --hostname / --port). These overrides are
  // applied in main.dart `run` and also honour backend/.env. Null = unset.

  /// `PORT` from the process environment or `.env`, or null.
  static int? get portOverride {
    final raw = _raw('PORT');
    return raw == null ? null : int.tryParse(raw);
  }

  /// `HOST` (IPv4/IPv6 literal, or `localhost` = 127.0.0.1), or null.
  static InternetAddress? get hostOverride {
    final raw = _raw('HOST');
    if (raw == null) return null;
    if (raw.toLowerCase() == 'localhost') return InternetAddress.loopbackIPv4;
    return InternetAddress.tryParse(raw);
  }

  // Rate limiting
  static int get maxLoginAttempts =>
      getInt('MAX_LOGIN_ATTEMPTS', defaultValue: 5);
  static int get loginLockoutMinutes =>
      getInt('LOGIN_LOCKOUT_MINUTES', defaultValue: 15);

  /// Returns the list of configuration problems (empty when valid).
  static List<String> configurationErrors() {
    final errors = <String>[];

    final secret = jwtSecret;
    if (secret.isEmpty) {
      errors.add(
        'JWT_SECRET is not set. Generate one with: openssl rand -base64 64',
      );
    } else if (secret == insecureDefaultJwtSecret) {
      errors.add(
        'JWT_SECRET uses the insecure placeholder value. '
        'Generate one with: openssl rand -base64 64',
      );
    } else if (secret.length < minJwtSecretLength) {
      errors.add(
        'JWT_SECRET must be at least $minJwtSecretLength characters long.',
      );
    }

    final urlSource = databaseUrlSource;
    if (urlSource != null) {
      try {
        DbConfig.parseUrl(_raw(urlSource)!, source: urlSource);
      } on FormatException catch (e) {
        errors.add(e.message);
      }
    }
    _checkPositiveInt(errors, 'DB_PORT', max: 65535);
    _checkPositiveInt(errors, 'PORT', max: 65535);
    if (_raw('HOST') != null && hostOverride == null) {
      errors.add(
        'HOST must be an IPv4/IPv6 address (e.g. 0.0.0.0, 127.0.0.1, ::) '
        'or "localhost".',
      );
    }
    _checkPositiveInt(errors, 'DB_POOL_SIZE', max: 100);
    _checkPositiveInt(errors, 'ACCESS_TOKEN_EXPIRY_MINUTES');
    _checkPositiveInt(errors, 'REFRESH_TOKEN_EXPIRY_DAYS');
    _checkPositiveInt(errors, 'MAX_LOGIN_ATTEMPTS');
    _checkPositiveInt(errors, 'LOGIN_LOCKOUT_MINUTES');

    return errors;
  }

  /// Throws [ConfigException] if the configuration is not safe to start with.
  static void validate() {
    final errors = configurationErrors();
    if (errors.isNotEmpty) throw ConfigException(errors);
  }

  static void _checkPositiveInt(List<String> errors, String key, {int? max}) {
    final raw = _raw(key);
    if (raw == null) return; // default applies
    final value = int.tryParse(raw);
    if (value == null || value <= 0 || (max != null && value > max)) {
      errors.add(
        '$key must be a positive integer${max != null ? ' <= $max' : ''}.',
      );
    }
  }
}
