import 'dart:async';

import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/domain/user_profile.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_provider.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// Account A's first response for each call blocks on [gate]; every later
/// call answers immediately with account B's data.
class _AccountProgress extends FakeProgressRepository {
  final gate = Completer<void>();
  final _calls = <String, int>{};

  Future<bool> _isAccountA(String method) async {
    final n = _calls[method] = (_calls[method] ?? 0) + 1;
    if (n == 1) {
      await gate.future;
      return true;
    }
    return false;
  }

  @override
  Future<List<WeightEntry>> getWeightLog({
    int limit = 50,
    int offset = 0,
  }) async => await _isAccountA('weight')
      ? [const WeightEntry(id: 'a', weight: 199.9)]
      : [const WeightEntry(id: 'b', weight: 150)];

  @override
  Future<List<Goal>> getGoals({int limit = 50, int offset = 0}) async =>
      await _isAccountA('goals')
      ? [const Goal(id: 'ga', title: 'A goal')]
      : [const Goal(id: 'gb', title: 'B goal')];

  @override
  Future<List<WorkoutSession>> getSessions({
    int limit = 50,
    int offset = 0,
  }) async => await _isAccountA('sessions')
      ? [const WorkoutSession(id: 'sa', workoutName: 'A session')]
      : [const WorkoutSession(id: 'sb', workoutName: 'B session')];
}

class _AccountWater extends FakeWaterRepository {
  final gate = Completer<void>();
  int _calls = 0;

  @override
  Future<int> getTodayGlasses() async {
    if (++_calls == 1) {
      await gate.future;
      return 7;
    }
    return 2;
  }

  @override
  Future<int> setTodayGlasses(int value) async {
    await gate.future;
    return value;
  }
}

class _AccountWorkouts extends FakeWorkoutRepository {
  final gate = Completer<void>();
  int _listCalls = 0;
  int _dayCalls = 0;

  @override
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  }) async {
    if (++_listCalls == 1) {
      await gate.future;
      return const [Workout(id: 'wa', name: 'A routine')];
    }
    return const [Workout(id: 'wb', name: 'B routine')];
  }

  @override
  Future<Workout?> getWorkoutOfTheDay() async {
    if (++_dayCalls == 1) {
      await gate.future;
      return const Workout(id: 'da', name: 'A workout');
    }
    return const Workout(id: 'db', name: 'B workout');
  }
}

class _GatedAuth extends FakeAuthRepository {
  final gate = Completer<void>();

  @override
  Future<UserProfile> currentUser() async {
    await gate.future;
    return testUser;
  }
}

class _Accounts {
  final progress = _AccountProgress();
  final water = _AccountWater();
  final workouts = _AccountWorkouts();

  TestApp app() => TestApp(
    auth: FakeAuthRepository(
      session: const SessionCheck(
        SessionStatus.authenticated,
        profile: testUser,
      ),
    ),
    progress: progress,
    water: water,
    workouts: workouts,
  );

  void releaseAccountA() {
    progress.gate.complete();
    water.gate.complete();
    workouts.gate.complete();
  }
}

/// Lets pending microtasks and a few frames run. Loading indicators animate
/// forever while account A is blocked, so pumpAndSettle cannot be used.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('logout -> late account-A responses restore nothing', (
    tester,
  ) async {
    final accounts = _Accounts();
    await tester.pumpWidget(accounts.app().build());
    await settle(tester); // A is signed in; all A requests are in flight.

    await TestApp.read<AuthProvider>(tester).logout();
    await settle(tester);
    accounts.releaseAccountA();
    await settle(tester);

    final progress = TestApp.read<ProgressProvider>(tester);
    expect(progress.weightLog, isEmpty);
    expect(progress.goals, isEmpty);
    expect(progress.sessions, isEmpty);
    expect(progress.hasLoaded, isFalse);
    expect(TestApp.read<HydrationProvider>(tester).glasses, isNull);
    expect(TestApp.read<DashboardProvider>(tester).workoutOfTheDay, isNull);
    expect(TestApp.read<WorkoutProvider>(tester).workouts, isEmpty);
  });

  testWidgets('logout -> account B signs in -> late account-A responses do '
      'not overwrite B', (tester) async {
    final accounts = _Accounts();
    await tester.pumpWidget(accounts.app().build());
    await settle(tester);

    final auth = TestApp.read<AuthProvider>(tester);
    await auth.logout();
    await settle(tester);
    expect(await auth.login('b@example.com', 'Secret123'), isTrue);

    final progress = TestApp.read<ProgressProvider>(tester);
    final water = TestApp.read<HydrationProvider>(tester);
    final dashboard = TestApp.read<DashboardProvider>(tester);
    final workouts = TestApp.read<WorkoutProvider>(tester);
    await progress.ensureLoaded();
    await water.ensureLoaded();
    await dashboard.ensureLoaded();
    await workouts.ensureLoaded();
    expect(progress.latestWeight, 150);

    accounts.releaseAccountA();
    await settle(tester);

    expect(progress.latestWeight, 150);
    expect(progress.goals.single.title, 'B goal');
    expect(progress.sessions.single.workoutName, 'B session');
    expect(water.glasses, 2);
    expect(dashboard.workoutOfTheDay?.name, 'B workout');
    expect(workouts.workouts.single.name, 'B routine');
  });

  test('progress: goal update finishing after sign-out is dropped', () async {
    final provider = ProgressProvider(repository: FakeProgressRepository());
    await provider.load();

    final update = provider.setGoalCompleted('g1', completed: true);
    provider.resetForSignOut();
    await update;

    expect(provider.goals, isEmpty);
  });

  test('hydration: a save racing sign-out is discarded', () async {
    final water = _AccountWater();
    final provider = HydrationProvider(repository: water);
    final add = provider.addGlass();
    provider.resetForSignOut();
    water.gate.complete();
    await add;

    expect(provider.glasses, isNull);
    expect(provider.isSaving, isFalse);
  });

  test(
    'auth: a profile refresh in flight at logout cannot restore it',
    () async {
      final repo = _GatedAuth()
        ..session = const SessionCheck(
          SessionStatus.authenticated,
          profile: testUser,
        );
      final auth = AuthProvider(repository: repo);
      await auth.checkSession();

      final refresh = auth.refreshProfile();
      await auth.logout();
      repo.gate.complete();
      await refresh;

      expect(auth.profile, isNull);
    },
  );
}
