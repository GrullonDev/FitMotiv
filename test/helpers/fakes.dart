import 'package:fit_motiv/core/app/app.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/session/session_expiry_notifier.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/domain/user_profile.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const testUser = UserProfile(
  id: 'u1',
  email: 'ana@example.com',
  fullName: 'Ana Pérez',
  username: 'ana',
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.session = const SessionCheck(SessionStatus.unauthenticated),
  });

  SessionCheck session;
  ApiException? loginError;
  ApiException? registerError;
  int logoutCalls = 0;
  int validateCalls = 0;

  @override
  Future<SessionCheck> validateSession() async {
    validateCalls++;
    return session;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final error = loginError;
    if (error != null) throw error;
    return testUser;
  }

  @override
  Future<String> register({
    required String email,
    required String password,
    required String fullName,
    String username = '',
  }) async {
    final error = registerError;
    if (error != null) throw error;
    return 'ok';
  }

  @override
  Future<void> logout() async => logoutCalls++;

  @override
  Future<UserProfile> currentUser() async => testUser;
}

class FakeWorkoutRepository implements WorkoutRepository {
  List<Workout> workouts = const [
    Workout(
      id: 'w1',
      name: 'Morning Cardio',
      durationMinutes: 20,
      category: 'cardio',
      exercises: [Exercise(id: 'e1', name: 'Jumping Jacks', seconds: 30)],
    ),
  ];
  ApiException? error;

  @override
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  }) async {
    if (error != null) throw error!;
    return workouts
        .where((w) => category == null || w.category == category)
        .toList();
  }

  @override
  Future<Workout> getWorkout(String id) async {
    if (error != null) throw error!;
    return workouts.firstWhere((w) => w.id == id);
  }

  @override
  Future<Workout?> getWorkoutOfTheDay() async {
    if (error != null) throw error!;
    return workouts.isEmpty ? null : workouts.first;
  }
}

class FakeProgressRepository implements ProgressRepository {
  List<WeightEntry> weights = [const WeightEntry(id: 'wt1', weight: 160.5)];
  List<Goal> goals = [const Goal(id: 'g1', title: 'Run 5k')];
  List<WorkoutSession> sessions = [];
  ApiException? error;
  final List<String> loggedSessions = [];

  void _check() {
    if (error != null) throw error!;
  }

  @override
  Future<List<WeightEntry>> getWeightLog({
    int limit = 50,
    int offset = 0,
  }) async {
    _check();
    return weights;
  }

  @override
  Future<WeightEntry> logWeight(double weight, {String notes = ''}) async {
    _check();
    final entry = WeightEntry(id: 'n${weights.length}', weight: weight);
    weights = [entry, ...weights];
    return entry;
  }

  @override
  Future<List<Goal>> getGoals({int limit = 50, int offset = 0}) async {
    _check();
    return goals;
  }

  @override
  Future<Goal> createGoal({
    required String title,
    String description = '',
    double targetValue = 0,
    String unit = '',
  }) async {
    _check();
    final goal = Goal(id: 'g${goals.length + 1}', title: title);
    goals = [goal, ...goals];
    return goal;
  }

  @override
  Future<Goal> setGoalCompleted(
    String goalId, {
    required bool completed,
  }) async {
    _check();
    final goal = goals.firstWhere((g) => g.id == goalId);
    return Goal(id: goal.id, title: goal.title, isCompleted: completed);
  }

  @override
  Future<List<WorkoutSession>> getSessions({
    int limit = 50,
    int offset = 0,
  }) async {
    _check();
    return sessions;
  }

  @override
  Future<WorkoutSession> logSession({
    String? workoutId,
    required String workoutName,
    required int durationMinutes,
    required int caloriesBurned,
  }) async {
    _check();
    loggedSessions.add('$workoutId|$workoutName|$durationMinutes');
    return WorkoutSession(id: 's1', workoutName: workoutName);
  }
}

class FakeWaterRepository implements WaterRepository {
  int glasses = 3;
  ApiException? error;

  @override
  Future<int> getTodayGlasses() async {
    if (error != null) throw error!;
    return glasses;
  }

  @override
  Future<int> setTodayGlasses(int value) async {
    if (error != null) throw error!;
    return glasses = value;
  }
}

class FakeQuoteRepository implements QuoteRepository {
  @override
  DailyQuote today() =>
      const DailyQuote(id: 'qt', en: 'Stay strong', es: 'Mantente firme');
}

const testConfig = AppConfig(
  apiBaseUrl: 'http://api.test',
  environment: AppEnvironment.dev,
  httpLogging: false,
);

class TestApp {
  TestApp({
    FakeAuthRepository? auth,
    FakeWorkoutRepository? workouts,
    FakeProgressRepository? progress,
    FakeWaterRepository? water,
    AppConfig config = testConfig,
    this.locale = const Locale('en'),
  }) : auth = auth ?? FakeAuthRepository(),
       workouts = workouts ?? FakeWorkoutRepository(),
       progress = progress ?? FakeProgressRepository(),
       water = water ?? FakeWaterRepository(),
       _config = config;

  final FakeAuthRepository auth;
  final FakeWorkoutRepository workouts;
  final FakeProgressRepository progress;
  final FakeWaterRepository water;
  final quotes = FakeQuoteRepository();
  final sessionExpiry = SessionExpiryNotifier();
  final AppConfig _config;
  final Locale locale;

  Widget build() => FitMotivApp(
    config: _config,
    authRepository: auth,
    workoutRepository: workouts,
    progressRepository: progress,
    waterRepository: water,
    quoteRepository: quotes,
    sessionExpiry: sessionExpiry,
    locale: locale,
  );

  /// Reads an app-level provider from the running app.
  static T read<T>(WidgetTester tester) =>
      tester.element(find.byType(Navigator).first).read<T>();
}
