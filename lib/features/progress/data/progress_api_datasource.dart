import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';

/// Weight log, goals and workout sessions over HTTP (authenticated).
/// Errors propagate as `ApiException`; nothing is swallowed into `[]`.
class ProgressApiDatasource implements ProgressRepository {
  ProgressApiDatasource(this._client);

  final ApiClient _client;

  static const _base = '/api/v1/progress';

  Map<String, dynamic> _page(int limit, int offset) => {
    'limit': limit,
    'offset': offset,
  };

  @override
  Future<List<WeightEntry>> getWeightLog({
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await _client.get(
      '$_base/weight',
      query: _page(limit, offset),
    );
    return ApiClient.asList(data).map(WeightEntry.fromJson).toList();
  }

  @override
  Future<WeightEntry> logWeight(double weight, {String notes = ''}) async {
    final data = await _client.post(
      '$_base/weight',
      data: {'weight': weight, 'notes': notes},
    );
    return WeightEntry.fromJson(ApiClient.asMap(data));
  }

  @override
  Future<List<Goal>> getGoals({int limit = 50, int offset = 0}) async {
    final data = await _client.get('$_base/goals', query: _page(limit, offset));
    return ApiClient.asList(data).map(Goal.fromJson).toList();
  }

  @override
  Future<Goal> createGoal({
    required String title,
    String description = '',
    double targetValue = 0,
    String unit = '',
  }) async {
    final data = await _client.post(
      '$_base/goals',
      data: {
        'title': title,
        'description': description,
        'target_value': targetValue,
        'unit': unit,
      },
    );
    return Goal.fromJson(ApiClient.asMap(data));
  }

  @override
  Future<Goal> setGoalCompleted(
    String goalId, {
    required bool completed,
  }) async {
    final data = await _client.patch(
      '$_base/goals/${Uri.encodeComponent(goalId)}',
      data: {'is_completed': completed},
    );
    return Goal.fromJson(ApiClient.asMap(data));
  }

  @override
  Future<List<WorkoutSession>> getSessions({
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await _client.get(
      '$_base/sessions',
      query: _page(limit, offset),
    );
    return ApiClient.asList(data).map(WorkoutSession.fromJson).toList();
  }

  @override
  Future<WorkoutSession> logSession({
    String? workoutId,
    required String workoutName,
    required int durationMinutes,
    required int caloriesBurned,
  }) async {
    final data = await _client.post(
      '$_base/sessions',
      data: {
        'workout_id': workoutId,
        'workout_name': workoutName,
        'duration_minutes': durationMinutes,
        'calories_burned': caloriesBurned,
      },
    );
    return WorkoutSession.fromJson(ApiClient.asMap(data));
  }
}
