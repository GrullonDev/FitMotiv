import 'package:dart_frog/dart_frog.dart';

import '../utils/json_response.dart';
import '../utils/jwt_service.dart';

class AuthUser {
  const AuthUser({required this.id, required this.email});
  final String id;
  final String email;
}

/// Extracts an authenticated user from a valid *access* token, or null.
AuthUser? _authUserFrom(RequestContext context) {
  final payload = _verifiedPayload(context);
  if (payload == null || payload['type'] != 'access') return null;
  final userId = payload['sub'];
  final email = payload['email'];
  if (userId is! String || email is! String) return null;
  return AuthUser(id: userId, email: email);
}

Map<String, dynamic>? _verifiedPayload(RequestContext context) {
  final authHeader = context.request.headers['authorization'];
  if (authHeader == null || !authHeader.startsWith('Bearer ')) return null;
  final token = authHeader.substring(7).trim();
  if (token.isEmpty) return null;
  return JwtService.verifyToken(token);
}

/// Requires a valid access token; provides [AuthUser] to handlers.
Middleware authMiddleware() {
  return (handler) {
    return (context) async {
      final authHeader = context.request.headers['authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return jsonUnauthorized('Missing or invalid authorization header');
      }

      final payload = _verifiedPayload(context);
      if (payload == null) {
        return jsonUnauthorized('Invalid or expired token');
      }
      if (payload['type'] != 'access') {
        return jsonUnauthorized('Invalid token type');
      }

      final authUser = _authUserFrom(context);
      if (authUser == null) {
        return jsonUnauthorized('Invalid token payload');
      }

      return handler(context.provide<AuthUser>(() => authUser));
    };
  };
}

/// Provides [AuthUser] when a valid access token is present; otherwise the
/// request continues anonymously.
Middleware optionalAuthMiddleware() {
  return (handler) {
    return (context) async {
      final authUser = _authUserFrom(context);
      if (authUser != null) {
        return handler(context.provide<AuthUser>(() => authUser));
      }
      return handler(context);
    };
  };
}
