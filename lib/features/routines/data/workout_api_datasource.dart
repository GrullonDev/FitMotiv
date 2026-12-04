import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';

/// Workout catalog over HTTP. Errors propagate as `ApiException`.
///
/// Built-in workouts come back in English; they are localized with the
/// language the request was sent with ([languageCode], the same value as
/// `Accept-Language`), so a response always matches its request.
class WorkoutApiDatasource implements WorkoutRepository {
  WorkoutApiDatasource(this._client, {String Function()? languageCode})
    : _languageCode = languageCode ?? (() => 'en');

  final ApiClient _client;
  final String Function() _languageCode;

  static const _base = '/api/v1/workouts';

  @override
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  }) async {
    final language = _languageCode();
    final data = await _client.get(
      _base,
      query: {
        if (category != null && category.isNotEmpty) 'category': category,
        'limit': limit,
        'offset': offset,
      },
    );
    return [
      for (final json in ApiClient.asList(data))
        Workout.fromJson(json).localized(language),
    ];
  }

  @override
  Future<Workout> getWorkout(String id) async {
    final language = _languageCode();
    final data = await _client.get('$_base/${Uri.encodeComponent(id)}');
    return Workout.fromJson(ApiClient.asMap(data)).localized(language);
  }

  @override
  Future<Workout?> getWorkoutOfTheDay() async {
    final language = _languageCode();
    try {
      final data = await _client.get('$_base/random');
      return Workout.fromJson(ApiClient.asMap(data)).localized(language);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.notFound) return null;
      rethrow;
    }
  }
}
