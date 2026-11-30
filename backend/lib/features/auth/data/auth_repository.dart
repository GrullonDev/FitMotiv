import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:postgres/postgres.dart';

import '../../../core/config/env.dart';
import '../../../core/database/database.dart';
import '../../../core/utils/api_exception.dart';
import '../../../core/utils/jwt_service.dart';
import '../../../core/utils/password_hasher.dart';

class AuthRepository {
  AuthRepository(this._db);
  final Database _db;

  static const registerMessage =
      'If this email is available, your account has been created. '
      'Check your email to continue.';

  static const _invalidCredentials = 'Invalid email or password';

  // bcrypt hash of a random string, used to spend the same time verifying a
  // password when the email does not exist (mitigates timing enumeration).
  static final String _dummyHash = PasswordHasher.hash(
    'fitmotiv-dummy-password-${DateTime.now().microsecondsSinceEpoch}',
  );

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    String username = '',
    String bio = '',
    String fitnessGoal = '',
    String activityLevel = '',
    int age = 0,
    double height = 0.0,
    double weight = 0.0,
  }) async {
    final normalizedEmail = email.toLowerCase();
    final passwordHash = await PasswordHasher.hashAsync(password);

    try {
      return await _db.transaction((tx) async {
        // ON CONFLICT avoids revealing whether the email exists.
        final userResult = await tx.execute(
          Sql.named('''
            INSERT INTO users (email, password_hash)
            VALUES (@email, @password_hash)
            ON CONFLICT (email) DO NOTHING
            RETURNING id
          '''),
          parameters: {
            'email': normalizedEmail,
            'password_hash': passwordHash,
          },
        );

        if (userResult.isEmpty) {
          // Email already exists — same response as success.
          return {'message': registerMessage};
        }

        final userId = userResult.first[0] as String;

        // Usernames are public, so revealing a conflict is acceptable.
        if (username.isNotEmpty) {
          final existingUsername = await tx.execute(
            Sql.named('SELECT 1 FROM profiles WHERE username = @username'),
            parameters: {'username': username},
          );
          if (existingUsername.isNotEmpty) {
            throw const ConflictException('Username is already taken');
          }
        }

        await tx.execute(
          Sql.named('''
            INSERT INTO profiles (user_id, full_name, username, bio, fitness_goal, activity_level, age, height, weight)
            VALUES (@user_id, @full_name, @username, @bio, @fitness_goal, @activity_level, @age, @height, @weight)
          '''),
          parameters: {
            'user_id': userId,
            'full_name': fullName,
            'username': username.isEmpty
                ? 'user_${userId.replaceAll('-', '').substring(0, 12)}'
                : username,
            'bio': bio,
            'fitness_goal': fitnessGoal,
            'activity_level': activityLevel,
            'age': age,
            'height': height,
            'weight': weight,
          },
        );

        return {'message': registerMessage};
      });
    } on ServerException catch (e) {
      // Concurrent registration with the same username (unique index).
      if (e.code == '23505') {
        throw const ConflictException('Username is already taken');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.toLowerCase();

    final result = await _db.query(
      'SELECT id, password_hash, is_active, locked_until FROM users WHERE email = @email',
      parameters: {'email': normalizedEmail},
    );

    if (result.isEmpty) {
      await PasswordHasher.verifyAsync(password, _dummyHash);
      throw AuthException(_invalidCredentials);
    }

    final user = result.first;
    final userId = user[0] as String;
    final passwordHash = user[1] as String;
    final isActive = user[2] as bool? ?? false;
    final lockedUntil = user[3] as DateTime?;

    // Deactivated and locked accounts get the generic message too, so the
    // response does not reveal account state.
    if (!isActive) {
      await PasswordHasher.verifyAsync(password, _dummyHash);
      throw AuthException(_invalidCredentials);
    }
    if (lockedUntil != null && lockedUntil.isAfter(DateTime.now().toUtc())) {
      await PasswordHasher.verifyAsync(password, _dummyHash);
      throw AuthException(_invalidCredentials);
    }

    if (!await PasswordHasher.verifyAsync(password, passwordHash)) {
      // Atomic increment; an expired lock starts a fresh window.
      await _db.query(
        '''
        UPDATE users SET
          failed_login_attempts = CASE
            WHEN locked_until IS NOT NULL AND locked_until <= now() THEN 1
            ELSE COALESCE(failed_login_attempts, 0) + 1
          END,
          locked_until = CASE
            WHEN (CASE
                    WHEN locked_until IS NOT NULL AND locked_until <= now() THEN 1
                    ELSE COALESCE(failed_login_attempts, 0) + 1
                  END) >= @max_attempts
              THEN now() + (@lockout_minutes * interval '1 minute')
            WHEN locked_until IS NOT NULL AND locked_until <= now() THEN NULL
            ELSE locked_until
          END,
          updated_at = now()
        WHERE id = @id
        ''',
        parameters: {
          'id': userId,
          'max_attempts': Env.maxLoginAttempts,
          'lockout_minutes': Env.loginLockoutMinutes,
        },
      );
      throw AuthException(_invalidCredentials);
    }

    return _db.transaction((tx) async {
      await tx.execute(
        Sql.named(
          'UPDATE users SET failed_login_attempts = 0, locked_until = NULL WHERE id = @id',
        ),
        parameters: {'id': userId},
      );
      return _issueTokens(tx, userId, normalizedEmail);
    });
  }

  Future<Map<String, dynamic>> refreshToken(String refreshTokenValue) async {
    final payload = JwtService.verifyToken(refreshTokenValue);
    final userId = payload?['sub'];
    if (payload == null || payload['type'] != 'refresh' || userId is! String) {
      throw AuthException('Invalid refresh token');
    }

    final tokenHash = _hash(refreshTokenValue);

    final outcome = await _db.transaction<_RefreshOutcome>((tx) async {
      // Row lock: concurrent refreshes with the same token are serialized,
      // so only one of them can rotate it.
      final result = await tx.execute(
        Sql.named(
          'SELECT revoked, expires_at FROM refresh_tokens '
          'WHERE token_hash = @hash AND user_id = @user_id FOR UPDATE',
        ),
        parameters: {'hash': tokenHash, 'user_id': userId},
      );

      if (result.isEmpty) {
        return const _RefreshOutcome.failure('Invalid refresh token');
      }

      final isRevoked = result.first[0] as bool? ?? false;
      final expiresAt = result.first[1] as DateTime;

      if (isRevoked) {
        // Reuse of a rotated token: assume theft and revoke the whole family.
        // Returned (not thrown) so this UPDATE is committed.
        await tx.execute(
          Sql.named(
            'UPDATE refresh_tokens SET revoked = true WHERE user_id = @user_id AND revoked = false',
          ),
          parameters: {'user_id': userId},
        );
        return const _RefreshOutcome.failure('Token has been revoked');
      }

      if (expiresAt.isBefore(DateTime.now().toUtc())) {
        return const _RefreshOutcome.failure('Refresh token expired');
      }

      final userResult = await tx.execute(
        Sql.named(
          'SELECT email FROM users WHERE id = @id AND is_active = true',
        ),
        parameters: {'id': userId},
      );
      if (userResult.isEmpty) {
        return const _RefreshOutcome.failure('Invalid refresh token');
      }
      final email = userResult.first[0] as String;

      // Rotation: revoke the old token and issue a new pair atomically.
      await tx.execute(
        Sql.named(
          'UPDATE refresh_tokens SET revoked = true WHERE token_hash = @hash',
        ),
        parameters: {'hash': tokenHash},
      );

      return _RefreshOutcome.success(await _issueTokens(tx, userId, email));
    });

    final tokens = outcome.tokens;
    if (tokens == null) throw AuthException(outcome.error!);
    return tokens;
  }

  /// Revokes [refreshTokenValue] (only if it belongs to [userId]); when no
  /// token is given, revokes all of the user's refresh tokens.
  Future<void> logout(String userId, {String? refreshTokenValue}) async {
    if (refreshTokenValue != null && refreshTokenValue.isNotEmpty) {
      await _db.query(
        'UPDATE refresh_tokens SET revoked = true WHERE token_hash = @hash AND user_id = @user_id',
        parameters: {'hash': _hash(refreshTokenValue), 'user_id': userId},
      );
    } else {
      await _db.query(
        'UPDATE refresh_tokens SET revoked = true WHERE user_id = @user_id AND revoked = false',
        parameters: {'user_id': userId},
      );
    }
  }

  Future<Map<String, dynamic>> _issueTokens(
    TxSession tx,
    String userId,
    String email,
  ) async {
    final accessToken = JwtService.generateAccessToken(userId, email);
    final refreshToken = JwtService.generateRefreshToken(userId);

    await tx.execute(
      Sql.named(
        'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) '
        'VALUES (@user_id, @token_hash, @expires_at)',
      ),
      parameters: {
        'user_id': userId,
        'token_hash': _hash(refreshToken),
        'expires_at': DateTime.now().toUtc().add(
          Duration(days: Env.refreshTokenExpiryDays),
        ),
      },
    );

    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'bearer',
      'expires_in': Env.accessTokenExpiryMinutes * 60,
    };
  }

  static String _hash(String token) =>
      sha256.convert(utf8.encode(token)).toString();
}

class _RefreshOutcome {
  const _RefreshOutcome.success(Map<String, dynamic> this.tokens)
    : error = null;
  const _RefreshOutcome.failure(String this.error) : tokens = null;

  final Map<String, dynamic>? tokens;
  final String? error;
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
