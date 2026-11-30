import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:uuid/uuid.dart';

import '../config/env.dart';

class JwtService {
  static const issuer = 'fitmotiv-api';
  static const _uuid = Uuid();

  static String generateAccessToken(String userId, String email) {
    final jwt = JWT(
      {
        'sub': userId,
        'email': email,
        'type': 'access',
        // Unique id: two tokens issued in the same second must differ.
        'jti': _uuid.v4(),
      },
      issuer: issuer,
    );

    return jwt.sign(
      SecretKey(Env.jwtSecret),
      expiresIn: Duration(minutes: Env.accessTokenExpiryMinutes),
    );
  }

  static String generateRefreshToken(String userId) {
    final jwt = JWT(
      {
        'sub': userId,
        'type': 'refresh',
        // Refresh tokens are stored by hash with a UNIQUE constraint; without
        // a jti, two logins/refreshes in the same second would produce the
        // same token and fail the insert.
        'jti': _uuid.v4(),
      },
      issuer: issuer,
    );

    return jwt.sign(
      SecretKey(Env.jwtSecret),
      expiresIn: Duration(days: Env.refreshTokenExpiryDays),
    );
  }

  /// Returns the payload if the signature, expiry and issuer are valid.
  static Map<String, dynamic>? verifyToken(String token) {
    try {
      final jwt = JWT.verify(
        token,
        SecretKey(Env.jwtSecret),
        issuer: issuer,
      );
      final payload = jwt.payload;
      return payload is Map<String, dynamic> ? payload : null;
    } on JWTException {
      return null;
    } on FormatException {
      return null;
    }
  }

  static String? extractUserId(String token) {
    final payload = verifyToken(token);
    final sub = payload?['sub'];
    return sub is String ? sub : null;
  }
}
