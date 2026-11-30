// Opt-in smoke test against a running backend. Skipped unless
// FITMOTIV_API_URL is set, e.g.:
//
//   FITMOTIV_API_URL=http://localhost:18083 \
//     fvm flutter test test/integration/api_smoke_test.dart
//
// It registers a throwaway user: point it only at a disposable database.
import 'dart:io';

import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/network/dio_factory.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:fit_motiv/features/auth/data/auth_api_datasource.dart';
import 'package:fit_motiv/features/auth/data/auth_repository_impl.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/data/progress_api_datasource.dart';
import 'package:fit_motiv/features/routines/data/workout_api_datasource.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final apiUrl = Platform.environment['FITMOTIV_API_URL'] ?? '';
  final skip = apiUrl.isEmpty
      ? 'Set FITMOTIV_API_URL to run the live API smoke test'
      : null;

  test(
    'core flows against the live API',
    () async {
      final config = AppConfig(
        apiBaseUrl: AppConfig.normalizeOrigin(apiUrl),
        environment: AppEnvironment.dev,
        httpLogging: false,
      );
      final storage = InMemoryTokenStorage();
      var expired = 0;
      final client = ApiClient(
        createDio(
          config: config,
          tokenStorage: storage,
          onSessionExpired: () => expired++,
        ),
      );
      final auth = AuthRepositoryImpl(
        datasource: AuthApiDatasource(client),
        tokenStorage: storage,
      );
      final workouts = WorkoutApiDatasource(client);
      final progress = ProgressApiDatasource(client);
      final water = WaterApiDatasource(client);

      // Public catalog.
      final list = await workouts.getWorkouts(limit: 5);
      if (list.isNotEmpty) {
        final detail = await workouts.getWorkout(list.first.id);
        expect(detail.id, list.first.id);
      }
      await workouts.getWorkoutOfTheDay();
      final quote = await QuoteApiRepository(client).getDailyQuote();
      expect(quote.text, isNotEmpty);

      // Register + login.
      final email =
          'smoke_${DateTime.now().microsecondsSinceEpoch}@example.com';
      const password = 'Smoke1234';
      await auth.register(
        email: email,
        password: password,
        fullName: 'Smoke T',
      );
      expect(
        (await auth.validateSession()).status,
        SessionStatus.unauthenticated,
      );
      final profile = await auth.login(email: email, password: password);
      expect(profile.email, email);
      expect(
        (await auth.validateSession()).status,
        SessionStatus.authenticated,
      );

      // Hydration.
      final glasses = await water.getTodayGlasses();
      expect(await water.setTodayGlasses(glasses + 2), glasses + 2);
      expect(await water.getTodayGlasses(), glasses + 2);

      // Weight, goals, sessions.
      await progress.logWeight(160.5, notes: 'smoke');
      expect((await progress.getWeightLog()).first.weight, 160.5);
      final goal = await progress.createGoal(
        title: 'Smoke goal',
        targetValue: 3,
      );
      final toggled = await progress.setGoalCompleted(goal.id, completed: true);
      expect(toggled.isCompleted, isTrue);
      expect((await progress.getGoals()).any((g) => g.id == goal.id), isTrue);
      await progress.logSession(
        workoutId: list.isEmpty ? null : list.first.id,
        workoutName: 'Smoke session',
        durationMinutes: 3,
        caloriesBurned: 15,
      );
      expect((await progress.getSessions()).first.workoutName, 'Smoke session');

      // Seeded workouts carry exercises (contract v0.5): load details, check
      // the exercise shape, then complete one with the real player controller
      // and verify the session is stored and listed.
      final details = <Workout>[
        for (final w in await workouts.getWorkouts())
          await workouts.getWorkout(w.id),
      ];
      final withExercises = details
          .where((w) => w.exercises.isNotEmpty)
          .toList();
      expect(withExercises, isNotEmpty, reason: 'seed data has no exercises');
      var timed = 0;
      var repBased = 0;
      for (final w in withExercises) {
        final order = w.exercises.map((e) => e.sortOrder).toList();
        expect(order, [...order]..sort());
        for (final e in w.exercises) {
          expect(e.name, isNotEmpty);
          final hasSeconds = e.seconds != null && e.seconds! > 0;
          final hasReps = e.reps != null && e.reps! > 0;
          expect(hasSeconds != hasReps, isTrue, reason: 'exercise ${e.id}');
          if (hasSeconds) timed++;
          if (hasReps) repBased++;
        }
      }
      expect(timed, greaterThan(0));
      expect(repBased, greaterThan(0));

      final mixed = withExercises.firstWhere(
        (w) =>
            w.exercises.any((e) => e.isTimeBased) &&
            w.exercises.any((e) => !e.isTimeBased),
        orElse: () => withExercises.first,
      );
      final player = WorkoutSessionController(
        workout: mixed,
        progress: progress,
      )..start();
      try {
        var sawTimerTick = false;
        var guard = 0;
        while (player.phase != WorkoutPhase.completed && guard++ < 200) {
          if (!sawTimerTick &&
              player.phase == WorkoutPhase.exercise &&
              player.current.isTimeBased) {
            final before = player.remainingSeconds;
            await Future<void>.delayed(const Duration(milliseconds: 1200));
            expect(player.remainingSeconds, lessThan(before));
            sawTimerTick = true;
          }
          player.advance(); // finish exercise (reps) / skip timer or rest
        }
        expect(player.phase, WorkoutPhase.completed);
        for (var i = 0; i < 100 && player.saveState != SaveState.saved; i++) {
          if (player.saveState == SaveState.failed) break;
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(
          player.saveState,
          SaveState.saved,
          reason: '${player.saveError}',
        );
      } finally {
        player.dispose();
      }
      final latest = (await progress.getSessions()).first;
      expect(latest.workoutName, mixed.name);
      expect(latest.workoutId, mixed.id);
      expect(latest.durationMinutes, greaterThanOrEqualTo(1));

      // Expired/invalid access token: the interceptor refreshes transparently.
      final refreshBefore = await storage.getRefreshToken();
      storage.accessToken = 'invalid-access-token';
      expect((await auth.currentUser()).email, email);
      expect(await storage.getRefreshToken(), isNot(refreshBefore));
      expect(expired, 0);

      // Logout revokes the refresh token; a later 401 ends the session.
      final revokedRefresh = await storage.getRefreshToken();
      await auth.logout();
      expect(await storage.hasTokens(), isFalse);
      storage
        ..accessToken = 'invalid-access-token'
        ..refreshToken = revokedRefresh;
      await expectLater(
        auth.currentUser(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
      expect(expired, 1);
      expect(await storage.hasTokens(), isFalse);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
