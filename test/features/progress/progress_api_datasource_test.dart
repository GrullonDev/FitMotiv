import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/data/progress_api_datasource.dart';
import 'package:fit_motiv/features/routines/data/workout_api_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http.dart';

Matcher throwsApi(ApiErrorKind kind) =>
    throwsA(isA<ApiException>().having((e) => e.kind, 'kind', kind));

void main() {
  late FakeHttpAdapter api;
  late ProgressApiDatasource progress;

  setUp(() {
    api = FakeHttpAdapter((_) async => ok([]));
    progress = ProgressApiDatasource(ApiClient(fakeDio(api)));
  });

  group('error propagation (no silent empty lists)', () {
    test('server error on weight log throws instead of returning []', () {
      api.handler = (_) async => failure(500, 'Internal error');
      expect(progress.getWeightLog(), throwsApi(ApiErrorKind.server));
    });

    test('network error on goals throws a network error', () {
      api.handler = connectionError;
      expect(progress.getGoals(), throwsApi(ApiErrorKind.network));
    });

    test('401 on sessions surfaces as unauthorized', () {
      api.handler = (_) async => failure(401, 'Authentication required');
      expect(progress.getSessions(), throwsApi(ApiErrorKind.unauthorized));
    });

    test('unexpected payload shape is an invalid response', () {
      api.handler = (_) async => ok({'unexpected': true});
      expect(progress.getWeightLog(), throwsApi(ApiErrorKind.invalidResponse));
    });

    test('validation errors keep the server message', () async {
      api.handler = (_) async => failure(400, 'Valid weight is required');
      try {
        await progress.logWeight(-1);
        fail('expected ApiException');
      } on ApiException catch (e) {
        expect(e.kind, ApiErrorKind.validation);
        expect(e.message, 'Valid weight is required');
      }
    });
  });

  test('parses weight entries and sends pagination parameters', () async {
    api.handler = (_) async => ok([
      {
        'id': '1',
        'weight': 160.5,
        'notes': '',
        'recorded_at': '2026-11-01T10:00:00Z',
      },
      {'id': '2', 'weight': '162.0', 'notes': 'numeric string tolerated'},
    ]);

    final entries = await progress.getWeightLog(limit: 20, offset: 40);

    expect(entries.map((e) => e.weight), [160.5, 162.0]);
    expect(api.requests.single.path, '/api/v1/progress/weight');
    expect(api.requests.single.queryParameters, {'limit': 20, 'offset': 40});
  });

  test('accepts a paginated object with items', () async {
    api.handler = (_) async => ok({
      'items': [
        {'id': 'g1', 'title': 'Run 5k', 'is_completed': false},
      ],
      'total': 1,
    });

    final goals = await progress.getGoals();
    expect(goals.single.title, 'Run 5k');
  });

  test('logSession sends a null workout_id instead of a fake id', () async {
    api.handler = (_) async =>
        ok({'id': 's1', 'workout_name': 'Free'}, status: 201);

    await progress.logSession(
      workoutName: 'Free',
      durationMinutes: 5,
      caloriesBurned: 25,
    );

    expect(api.requests.single.data, {
      'workout_id': null,
      'workout_name': 'Free',
      'duration_minutes': 5,
      'calories_burned': 25,
    });
  });

  test('water uses GET/PUT /api/v1/nutrition/water', () async {
    final water = WaterApiDatasource(ApiClient(fakeDio(api)));
    api.handler = (o) async =>
        ok({'glasses': o.method == 'PUT' ? 5 : 2, 'date': '2026-11-29'});

    expect(await water.getTodayGlasses(), 2);
    expect(await water.setTodayGlasses(5), 5);
    expect(api.requests.map((r) => '${r.method} ${r.path}'), [
      'GET /api/v1/nutrition/water',
      'PUT /api/v1/nutrition/water',
    ]);
    expect(api.requests.last.data, {'glasses': 5});
  });

  test('workout of the day: 404 means none, other errors propagate', () async {
    final workouts = WorkoutApiDatasource(ApiClient(fakeDio(api)));
    api.handler = (_) async => failure(404, 'No workouts available');
    expect(await workouts.getWorkoutOfTheDay(), isNull);

    api.handler = (_) async => failure(503, 'down');
    expect(workouts.getWorkoutOfTheDay(), throwsApi(ApiErrorKind.server));
  });

  test('unconfigured client fails fast without a request', () {
    final client = ApiClient(fakeDio(api), isConfigured: false);
    expect(
      ProgressApiDatasource(client).getGoals(),
      throwsApi(ApiErrorKind.notConfigured),
    );
    expect(api.requests, isEmpty);
  });
}
