import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import '../lib/core/database/database.dart';
import '../lib/core/middleware/error_handler.dart';
import '../lib/core/middleware/request_logger.dart' as logger;
import '../lib/core/utils/json_response.dart';
import '../lib/server_init.dart';

// Order (outermost first): request logger -> error handler -> init guard ->
// Database provider -> route.
Handler middleware(Handler handler) {
  return handler
      .use(provider<Database>((_) => Database.instance))
      .use(_initMiddleware())
      .use(errorHandler())
      .use(logger.requestLogger());
}

/// Normally a no-op: `main.dart`'s `init` hook initializes the server before
/// it listens. Kept as a guard (e.g. after a failed init in `dart_frog dev`),
/// returning 503 instead of serving requests against an uninitialized server.
Middleware _initMiddleware() {
  return (handler) {
    return (context) async {
      if (!isServerInitialized) {
        try {
          await ensureInitialized();
        } on Object catch (e) {
          stderr.writeln('[Server] Initialization failed: ${e.runtimeType}');
          return jsonError(
            'Service unavailable',
            statusCode: HttpStatus.serviceUnavailable,
          );
        }
      }
      return handler(context);
    };
  };
}
