import 'package:postgres/postgres.dart';

import '../../../core/database/database.dart';
import '../../../core/utils/api_exception.dart';
import '../../../core/utils/request_helpers.dart' show Pagination;

class ProgressRepository {
  ProgressRepository(this._db);
  final Database _db;

  // --- Weight Log ---

  /// Returns up to `pagination.fetchLimit` rows (see `jsonPaginated`).
  Future<List<Map<String, dynamic>>> getWeightLog(
    String userId,
    Pagination pagination,
  ) async {
    final result = await _db.query(
      '''
      SELECT id, weight, notes, recorded_at, created_at
      FROM weight_log
      WHERE user_id = @user_id
      ORDER BY recorded_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: {
        'user_id': userId,
        'limit': pagination.fetchLimit,
        'offset': pagination.offset,
      },
    );
    return result.map(_weightFromRow).toList();
  }

  Future<Map<String, dynamic>> logWeight(
    String userId,
    double weight, {
    String notes = '',
  }) async {
    final result = await _db.query(
      '''
      INSERT INTO weight_log (user_id, weight, notes)
      VALUES (@user_id, @weight, @notes)
      RETURNING id, weight, notes, recorded_at, created_at
      ''',
      parameters: {'user_id': userId, 'weight': weight, 'notes': notes},
    );
    return _weightFromRow(result.first);
  }

  // --- Goals ---

  static const _goalColumns =
      'id, title, description, target_value, current_value, unit, icon, '
      'is_completed, deadline, created_at';

  Future<List<Map<String, dynamic>>> getGoals(
    String userId,
    Pagination pagination,
  ) async {
    final result = await _db.query(
      '''
      SELECT $_goalColumns
      FROM goals
      WHERE user_id = @user_id
      ORDER BY created_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: {
        'user_id': userId,
        'limit': pagination.fetchLimit,
        'offset': pagination.offset,
      },
    );
    return result.map(_goalFromRow).toList();
  }

  Future<Map<String, dynamic>> createGoal(
    String userId, {
    required String title,
    String description = '',
    double targetValue = 0,
    String unit = '',
    String icon = 'flag',
    DateTime? deadline,
  }) async {
    final result = await _db.query(
      '''
      INSERT INTO goals (user_id, title, description, target_value, unit, icon, deadline)
      VALUES (@user_id, @title, @description, @target_value, @unit, @icon, @deadline)
      RETURNING $_goalColumns
      ''',
      parameters: {
        'user_id': userId,
        'title': title,
        'description': description,
        'target_value': targetValue,
        'unit': unit,
        'icon': icon,
        'deadline': deadline,
      },
    );
    return _goalFromRow(result.first);
  }

  /// Toggles `is_completed`, or sets it to [completed] when given.
  /// Returns null if the goal does not exist or belongs to another user.
  Future<Map<String, dynamic>?> setGoalCompleted(
    String userId,
    String goalId, {
    bool? completed,
  }) async {
    final result = await _db.query(
      '''
      UPDATE goals
      SET is_completed = COALESCE(@completed::boolean, NOT is_completed),
          updated_at = now()
      WHERE id = @id AND user_id = @user_id
      RETURNING $_goalColumns
      ''',
      parameters: {'id': goalId, 'user_id': userId, 'completed': completed},
    );
    if (result.isEmpty) return null;
    return _goalFromRow(result.first);
  }

  // --- Workout Sessions ---

  Future<List<Map<String, dynamic>>> getWorkoutSessions(
    String userId,
    Pagination pagination,
  ) async {
    final result = await _db.query(
      '''
      SELECT id, workout_id, workout_name, duration_minutes,
             calories_burned, notes, completed_at, created_at
      FROM workout_sessions
      WHERE user_id = @user_id
      ORDER BY completed_at DESC, id DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: {
        'user_id': userId,
        'limit': pagination.fetchLimit,
        'offset': pagination.offset,
      },
    );
    return result.map(_sessionFromRow).toList();
  }

  Future<Map<String, dynamic>> logWorkoutSession(
    String userId, {
    required String workoutName,
    String? workoutId,
    int durationMinutes = 0,
    int caloriesBurned = 0,
    String notes = '',
  }) async {
    try {
      final result = await _db.query(
        '''
        INSERT INTO workout_sessions (user_id, workout_id, workout_name, duration_minutes, calories_burned, notes)
        VALUES (@user_id, @workout_id::uuid, @workout_name, @duration_minutes, @calories_burned, @notes)
        RETURNING id, workout_id, workout_name, duration_minutes, calories_burned, notes, completed_at, created_at
        ''',
        parameters: {
          'user_id': userId,
          'workout_id': workoutId,
          'workout_name': workoutName,
          'duration_minutes': durationMinutes,
          'calories_burned': caloriesBurned,
          'notes': notes,
        },
      );
      return _sessionFromRow(result.first);
    } on ServerException catch (e) {
      if (e.code == '23503') {
        // foreign_key_violation: workout_id does not exist
        throw BadRequestException(
          'workout_id does not reference an existing workout',
          field: 'workout_id',
        );
      }
      rethrow;
    }
  }

  // --- Row mappers ---

  static String? _iso(Object? value) =>
      value is DateTime ? value.toUtc().toIso8601String() : null;

  Map<String, dynamic> _weightFromRow(List<dynamic> row) => {
    'id': row[0],
    'weight': row[1],
    'notes': row[2],
    'recorded_at': _iso(row[3]),
    'created_at': _iso(row[4]),
  };

  Map<String, dynamic> _goalFromRow(List<dynamic> row) => {
    'id': row[0],
    'title': row[1],
    'description': row[2],
    'target_value': row[3],
    'current_value': row[4],
    'unit': row[5],
    'icon': row[6],
    'is_completed': row[7],
    'deadline': _iso(row[8]),
    'created_at': _iso(row[9]),
  };

  Map<String, dynamic> _sessionFromRow(List<dynamic> row) => {
    'id': row[0],
    'workout_id': row[1],
    'workout_name': row[2],
    'duration_minutes': row[3],
    'calories_burned': row[4],
    'notes': row[5],
    'completed_at': _iso(row[6]),
    'created_at': _iso(row[7]),
  };
}
