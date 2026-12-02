import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import 'lib/core/config/env.dart';
import 'lib/server_init.dart';

/// Runs once before the server starts listening. If configuration or the
/// database is invalid, the process exits (code 255) instead of serving.
Future<void> init(InternetAddress ip, int port) async {
  try {
    await ensureInitialized();
  } on ConfigException catch (e) {
    await _fatal('$e');
  } on Object catch (e) {
    // Type only: driver messages can contain connection details.
    await _fatal('Server initialization failed: ${e.runtimeType}');
  }
}

Future<Never> _fatal(String message) async {
  stderr.writeln('[FATAL] $message');
  await stderr.flush();
  exit(255);
}

/// Binds the server. `HOST` / `PORT` (process environment first, then
/// backend/.env) override the address and port chosen by dart_frog
/// (`dart_frog build` output: all interfaces, `$PORT` from the process
/// environment or 8080; `dart_frog dev`: `--hostname` / `--port`).
Future<HttpServer> run(Handler handler, InternetAddress ip, int port) async {
  final address = Env.hostOverride ?? ip;
  final bindPort = Env.portOverride ?? port;
  final server = await serve(handler, address, bindPort);
  stdout.writeln(
    '[Server] Listening on ${server.address.address}:${server.port}',
  );
  return server;
}
