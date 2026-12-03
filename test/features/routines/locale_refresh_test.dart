// A language change reloads routine data; responses still in flight for
// the previous language never overwrite the new ones.
import 'dart:async';

import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Each call returns a future completed by the test, in any order.
class _ControlledRepo implements WorkoutRepository {
  final lists = <Completer<List<Workout>>>[];
  final daily = <Completer<Workout?>>[];
  final categories = <String?>[];

  @override
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  }) {
    categories.add(category);
    return (lists..add(Completer())).last.future;
  }

  @override
  Future<Workout> getWorkout(String id) => throw UnimplementedError();

  @override
  Future<Workout?> getWorkoutOfTheDay() =>
      (daily..add(Completer())).last.future;
}

class _Quotes implements QuoteRepository {
  @override
  DailyQuote today() => const DailyQuote(id: 'q', en: 'q', es: 'q');
}

Workout w(String name) => Workout(id: 'w1', name: name, category: 'cardio');

void main() {
  test('WorkoutProvider: a refresh supersedes the in-flight load', () async {
    final repo = _ControlledRepo();
    final p = WorkoutProvider(repository: repo);

    final first = p.load(category: 'cardio');
    final second = p.refreshForLocale();
    expect(repo.categories, ['cardio', 'cardio']);

    repo.lists[1].complete([w('Cardio rápido')]);
    await second;
    repo.lists[0].complete([w('Quick Cardio')]); // late, old language
    await first;

    expect(p.workouts.single.name, 'Cardio rápido');
    expect(p.isLoading, isFalse);
    expect(p.category, 'cardio');
  });

  test('WorkoutProvider: no refresh before the first load', () async {
    final repo = _ControlledRepo();
    await WorkoutProvider(repository: repo).refreshForLocale();
    expect(repo.lists, isEmpty);
  });

  test('DashboardProvider: a refresh supersedes the in-flight load', () async {
    final repo = _ControlledRepo();
    final p = DashboardProvider(quotes: _Quotes(), workouts: repo);

    final first = p.load();
    final second = p.refreshForLocale();
    repo.daily[1].complete(w('Cardio rápido'));
    await second;
    repo.daily[0].complete(w('Quick Cardio'));
    await first;

    expect(p.workoutOfTheDay!.name, 'Cardio rápido');
    expect(p.isLoading, isFalse);
  });
}
