import 'dart:async';
import 'dart:io';

import 'core/config/env.dart';
import 'core/database/database.dart';
import 'core/database/migrator.dart';
import 'database/seeds/seed_data.dart';

Future<void>? _initFuture;
bool _initialized = false;

/// True once [ensureInitialized] has completed successfully.
bool get isServerInitialized => _initialized;

/// Validates configuration, connects to the database, runs migrations and
/// seeds. Called from the `init` hook in `main.dart` (so a bad configuration
/// prevents the server from starting) and defensively from the root
/// middleware.
///
/// Concurrent callers share one in-flight initialization. A failure is
/// propagated to every waiting caller and the next call retries.
Future<void> ensureInitialized() {
  if (_initialized) return Future.value();
  return _initFuture ??= _initialize().then(
    (_) {
      _initialized = true;
    },
    onError: (Object error, StackTrace stackTrace) {
      _initFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    },
  );
}

Future<void> _initialize() async {
  stdout.writeln('[Server] Loading environment...');
  Env.load();

  // Throws ConfigException (e.g. missing/placeholder JWT_SECRET) before any
  // connection is attempted.
  Env.validate();

  stdout.writeln('[Server] Connecting to database...');
  await Database.instance.initialize();

  stdout.writeln('[Server] Running migrations...');
  await Migrator(Database.instance).run();

  stdout.writeln('[Server] Seeding data...');
  await SeedData(Database.instance).run();

  stdout.writeln('[Server] Initialization complete');
}
