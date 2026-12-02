import 'dart:io';

import 'package:postgres/postgres.dart';

import '../config/env.dart';

/// PostgreSQL access through a connection pool (shared by all requests).
class Database {
  Database._();
  static Database? _instance;
  static Database get instance => _instance ??= Database._();

  Pool<void>? _pool;
  Future<void>? _initializing;

  bool get isInitialized => _pool != null && _initializing == null;

  /// Opens the pool and verifies connectivity with `SELECT 1`.
  ///
  /// Safe to call concurrently: all callers share the same in-flight
  /// initialization. If it fails, the next call retries.
  Future<void> initialize() {
    if (_pool != null && _initializing == null) return Future.value();
    return _initializing ??= _open().whenComplete(() => _initializing = null);
  }

  Future<void> _open() async {
    final pool = Pool<void>.withEndpoints(
      [
        Endpoint(
          host: Env.dbHost,
          port: Env.dbPort,
          database: Env.dbName,
          username: Env.dbUser,
          password: Env.dbPassword,
        ),
      ],
      settings: PoolSettings(
        maxConnectionCount: Env.dbPoolSize,
        sslMode: SslMode.disable,
        connectTimeout: const Duration(seconds: 10),
        queryTimeout: const Duration(seconds: 30),
      ),
    );

    try {
      // Pools connect lazily; fail fast on bad credentials/host.
      await pool.execute('SELECT 1');
    } on Object {
      await pool.close();
      rethrow;
    }

    _pool = pool;
    stdout.writeln(
      '[DB] Pool (max ${Env.dbPoolSize}) connected to PostgreSQL at '
      '${Env.dbHost}:${Env.dbPort}/${Env.dbName}',
    );
  }

  Pool<void> get pool {
    final pool = _pool;
    if (pool == null) {
      throw StateError('Database not initialized. Call initialize() first.');
    }
    return pool;
  }

  Future<Result> query(
    String sql, {
    Map<String, dynamic>? parameters,
  }) {
    return pool.execute(Sql.named(sql), parameters: parameters);
  }

  Future<T> transaction<T>(
    Future<T> Function(TxSession session) action,
  ) {
    return pool.runTx(action);
  }

  Future<void> close() async {
    final pool = _pool;
    _pool = null;
    if (pool != null) {
      await pool.close();
      stdout.writeln('[DB] Pool closed');
    }
  }
}
