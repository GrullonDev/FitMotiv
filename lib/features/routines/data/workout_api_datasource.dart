import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';

/// Workout catalog over HTTP. Errors propagate as `ApiException`.
class WorkoutApiDatasource implements WorkoutRepository {
  WorkoutApiDatasource(this._client);

  final ApiClient _client;

  static const _base = '/api/v1/workouts';

  @override
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await _client.get(
      _base,
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
        'limit': limit,
        'offset': offset,
      },
    );
    return ApiClient.asList(data).map(Workout.fromJson).toList();
  }

  @override
  Future<Workout> getWorkout(String id) async {
    final data = await _client.get('$_base/${Uri.encodeComponent(id)}');
    return Workout.fromJson(ApiClient.asMap(data));
  }

  @override
  Future<Workout?> getWorkoutOfTheDay() async {
    try {
      final data = await _client.get('$_base/random');
      return Workout.fromJson(ApiClient.asMap(data));
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.notFound) return null;
      rethrow;
    }
  }
}
