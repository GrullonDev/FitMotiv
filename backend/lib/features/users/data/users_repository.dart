import 'package:postgres/postgres.dart';

import '../../../core/database/database.dart';
import '../../../core/utils/api_exception.dart';

class UsersRepository {
  UsersRepository(this._db);
  final Database _db;

  Future<Map<String, dynamic>?> getProfile(String userId) async {
    final result = await _db.query(
      '''
      SELECT u.id, u.email, u.is_verified, u.created_at,
             p.full_name, p.username, p.bio, p.fitness_goal,
             p.activity_level, p.age, p.height, p.weight, p.avatar_url
      FROM users u
      JOIN profiles p ON p.user_id = u.id
      WHERE u.id = @user_id AND u.is_active = true
      ''',
      parameters: {'user_id': userId},
    );

    if (result.isEmpty) return null;

    final row = result.first;
    return {
      'id': row[0],
      'email': row[1],
      'is_verified': row[2],
      'created_at': (row[3] as DateTime).toIso8601String(),
      'full_name': row[4],
      'username': row[5],
      'bio': row[6],
      'fitness_goal': row[7],
      'activity_level': row[8],
      'age': row[9],
      'height': row[10],
      'weight': row[11],
      'avatar_url': row[12],
    };
  }

  /// Columns that `PATCH /users/me` may update. Values must already be
  /// validated/typed by the route (see routes/api/v1/users/me.dart).
  static const allowedFields = {
    'full_name',
    'username',
    'bio',
    'fitness_goal',
    'activity_level',
    'age',
    'height',
    'weight',
    'avatar_url',
  };

  Future<Map<String, dynamic>?> updateProfile(
    String userId,
    Map<String, dynamic> data,
  ) async {
    final updates = <String>[];
    final parameters = <String, dynamic>{'user_id': userId};

    // Column names come from the fixed allow-list, never from user input.
    for (final field in allowedFields) {
      if (data.containsKey(field) && data[field] != null) {
        updates.add('$field = @$field');
        parameters[field] = data[field];
      }
    }

    if (updates.isEmpty) return getProfile(userId);

    updates.add('updated_at = now()');

    final username = data['username'];
    if (username != null) {
      final existing = await _db.query(
        'SELECT 1 FROM profiles WHERE username = @username AND user_id != @user_id',
        parameters: {'username': username, 'user_id': userId},
      );
      if (existing.isNotEmpty) {
        throw const ConflictException('Username is already taken');
      }
    }

    try {
      await _db.query(
        'UPDATE profiles SET ${updates.join(', ')} WHERE user_id = @user_id',
        parameters: parameters,
      );
    } on ServerException catch (e) {
      if (e.code == '23505') {
        throw const ConflictException('Username is already taken');
      }
      rethrow;
    }

    return getProfile(userId);
  }
}
