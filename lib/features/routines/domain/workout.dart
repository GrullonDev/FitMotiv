import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    this.description = '',
    this.category = '',
    this.seconds,
    this.reps,
    this.restSeconds,
    this.sortOrder = 0,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'name'),
      description: Json.string(json, 'description'),
      category: Json.string(json, 'category'),
      seconds: Json.nullableInt(json, 'seconds'),
      reps: Json.nullableInt(json, 'reps'),
      restSeconds: Json.nullableInt(json, 'rest_seconds'),
      sortOrder: Json.integer(json, 'sort_order'),
    );
  }

  final String id;
  final String name;
  final String description;
  final String category;
  final int? seconds;
  final int? reps;

  /// Rest after this exercise; 0 = no rest, null = not specified.
  final int? restSeconds;
  final int sortOrder;

  bool get isTimeBased => seconds != null && seconds! > 0;

  /// Built-in catalog text in [languageCode]; English when missing.
  Exercise localized(String languageCode) => Exercise(
    id: id,
    name: BuiltinCatalog.exerciseName(name, languageCode),
    description: BuiltinCatalog.exerciseDescription(
      name,
      description,
      languageCode,
    ),
    category: category,
    seconds: seconds,
    reps: reps,
    restSeconds: restSeconds,
    sortOrder: sortOrder,
  );
}

class Workout {
  const Workout({
    required this.id,
    required this.name,
    String? sourceName,
    this.userId,
    this.description = '',
    this.durationMinutes = 0,
    this.difficulty = '',
    this.category = '',
    this.equipment = const [],
    this.exercises = const [],
  }) : sourceName = sourceName ?? name;

  factory Workout.fromJson(Map<String, dynamic> json) {
    final rawEquipment = json['equipment'];
    final rawExercises = json['exercises'];
    final exercises = rawExercises is List
        ? [
            for (final e in rawExercises)
              if (e is Map) Exercise.fromJson(Map<String, dynamic>.from(e)),
          ]
        : <Exercise>[];
    exercises.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Workout(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'name'),
      userId: Json.nullableString(json, 'user_id'),
      description: Json.string(json, 'description'),
      durationMinutes: Json.integer(json, 'duration'),
      difficulty: Json.string(json, 'difficulty'),
      category: Json.string(json, 'category'),
      equipment: rawEquipment is List
          ? rawEquipment.map((e) => e.toString()).toList()
          : const [],
      exercises: exercises,
    );
  }

  final String id;

  /// Display name (translated for built-in workouts).
  final String name;

  /// Name as served by the API (English for the built-in catalog). It is
  /// what a completed session stores, so history keeps a stable identity.
  final String sourceName;

  /// Owner of a user-created workout; null for the built-in catalog.
  final String? userId;
  final String description;
  final int durationMinutes;
  final String difficulty;
  final String category;
  final List<String> equipment;
  final List<Exercise> exercises;

  bool get isBuiltIn => userId == null;

  /// Built-in catalog text in [languageCode]. User-created workouts and
  /// missing translations keep the API text. IDs, category, difficulty and
  /// equipment stay as the API's stable identifiers.
  Workout localized(String languageCode) {
    if (!isBuiltIn) return this;
    return Workout(
      id: id,
      name: BuiltinCatalog.workoutName(sourceName, languageCode),
      sourceName: sourceName,
      userId: userId,
      description: BuiltinCatalog.workoutDescription(
        sourceName,
        description,
        languageCode,
      ),
      durationMinutes: durationMinutes,
      difficulty: difficulty,
      category: category,
      equipment: equipment,
      exercises: [for (final e in exercises) e.localized(languageCode)],
    );
  }
}

abstract class WorkoutRepository {
  Future<List<Workout>> getWorkouts({
    String? category,
    int limit = 50,
    int offset = 0,
  });

  /// Workout including its exercises.
  Future<Workout> getWorkout(String id);

  /// Returns null when the catalog is empty (404).
  Future<Workout?> getWorkoutOfTheDay();
}
