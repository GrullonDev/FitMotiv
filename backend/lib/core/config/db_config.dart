import 'dart:io';

import 'package:postgres/postgres.dart';

/// Resolved PostgreSQL connection settings.
///
/// Built from a connection URL (`DATABASE_URL_UNPOOLED` / `DATABASE_URL`,
/// e.g. Neon) or from the local `DB_*` variables. See `Env.dbConfig`.
class DbConfig {
  const DbConfig({
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    required this.sslMode,
    required this.source,
  });

  /// Parses a `postgres://` / `postgresql://` connection URL.
  ///
  /// TLS: unless the URL says `sslmode=disable`, the connection always uses
  /// [SslMode.verifyFull] (certificate chain and host name are verified),
  /// even for `sslmode=require` as printed by Neon. `sslmode=disable` is
  /// only accepted for loopback hosts (local development and tests).
  ///
  /// Parameters other than `sslmode` (e.g. Neon's `channel_binding`) are
  /// ignored: the driver does not implement SCRAM channel binding, and
  /// verify-full TLS already authenticates the server.
  ///
  /// Throws [FormatException] whose message never contains the URL or any
  /// part of the credentials. [source] names the variable for messages.
  factory DbConfig.parseUrl(String url, {required String source}) {
    final Uri uri;
    try {
      uri = Uri.parse(url.trim());
    } on FormatException {
      // Uri's own message would echo the URL (and its password).
      throw FormatException('$source is not a valid URL.');
    }

    if (uri.scheme != 'postgres' && uri.scheme != 'postgresql') {
      throw FormatException(
        '$source must start with postgres:// or postgresql://.',
      );
    }
    if (uri.host.isEmpty) {
      throw FormatException('$source has no host.');
    }

    // Uri treats an explicit `:0` as "no port" for unknown schemes.
    final explicitZeroPort =
        !uri.hasPort &&
        RegExp(r'^[^:/?#]+://[^/?#]*:0+(?:[/?#]|$)').hasMatch(url.trim());
    final port = uri.hasPort ? uri.port : 5432;
    if (explicitZeroPort || port < 1 || port > 65535) {
      throw FormatException('$source has an invalid port.');
    }

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length != 1) {
      throw FormatException('$source must name exactly one database.');
    }

    final userInfo = uri.userInfo;
    final colon = userInfo.indexOf(':');
    final rawUser = colon < 0 ? userInfo : userInfo.substring(0, colon);
    final rawPassword = colon < 0 ? null : userInfo.substring(colon + 1);
    final String username;
    final String? password;
    try {
      username = Uri.decodeComponent(rawUser);
      password = rawPassword == null ? null : Uri.decodeComponent(rawPassword);
    } on Object {
      throw FormatException('$source has invalid percent-encoding.');
    }
    if (username.isEmpty) {
      throw FormatException('$source has no user name.');
    }

    final SslMode sslMode;
    final requested = uri.queryParameters['sslmode']?.trim().toLowerCase();
    switch (requested) {
      case null:
      case '':
      case 'prefer':
      case 'allow':
      case 'require':
      case 'verify-ca':
      case 'verify-full':
        sslMode = SslMode.verifyFull;
      case 'disable':
        if (!isLoopbackHost(uri.host)) {
          throw FormatException(
            '$source: sslmode=disable is only allowed for localhost.',
          );
        }
        sslMode = SslMode.disable;
      default:
        throw FormatException('$source has an unsupported sslmode.');
    }

    return DbConfig(
      host: uri.host,
      port: port,
      // pathSegments are already percent-decoded.
      database: segments.single,
      username: username,
      password: password,
      sslMode: sslMode,
      source: source,
    );
  }

  final String host;
  final int port;
  final String database;
  final String username;
  final String? password;
  final SslMode sslMode;

  /// Where the settings came from (`DATABASE_URL_UNPOOLED`, `DATABASE_URL`
  /// or `DB_*`). Safe to log.
  final String source;

  Endpoint get endpoint => Endpoint(
    host: host,
    port: port,
    database: database,
    username: username,
    password: password,
  );

  /// libpq-style name of [sslMode], for logs.
  String get sslModeLabel => switch (sslMode) {
    SslMode.disable => 'disable',
    SslMode.require => 'require',
    SslMode.verifyFull => 'verify-full',
  };

  /// Log-safe description: no user name or password.
  String get description =>
      '$host:$port/$database (source $source, sslmode $sslModeLabel)';

  static bool isLoopbackHost(String host) {
    if (host.toLowerCase() == 'localhost') return true;
    return InternetAddress.tryParse(host)?.isLoopback ?? false;
  }
}
