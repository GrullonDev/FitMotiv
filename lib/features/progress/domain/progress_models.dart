import 'package:fit_motiv/core/network/api_client.dart';

class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.weight,
    this.notes = '',
    this.recordedAt,
  });

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    return WeightEntry(
      id: Json.string(json, 'id'),
      weight: Json.decimal(json, 'weight'),
      notes: Json.string(json, 'notes'),
      recordedAt: Json.date(json, 'recorded_at'),
    );
  }

  final String id;
  final double weight;
  final String notes;
  final DateTime? recordedAt;
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    this.description = '',
    this.targetValue = 0,
    this.currentValue = 0,
    this.unit = '',
    this.isCompleted = false,
    this.deadline,
  });

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: Json.string(json, 'id'),
      title: Json.string(json, 'title'),
      description: Json.string(json, 'description'),
      targetValue: Json.decimal(json, 'target_value'),
      currentValue: Json.decimal(json, 'current_value'),
      unit: Json.string(json, 'unit'),
      isCompleted: Json.boolean(json, 'is_completed'),
      deadline: Json.date(json, 'deadline'),
    );
  }

  final String id;
  final String title;
  final String description;
  final double targetValue;
  final double currentValue;
  final String unit;
  final bool isCompleted;
  final DateTime? deadline;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.workoutName,
    this.workoutId,
    this.durationMinutes = 0,
    this.caloriesBurned = 0,
    this.completedAt,
  });

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    return WorkoutSession(
      id: Json.string(json, 'id'),
      workoutId: Json.nullableString(json, 'workout_id'),
      workoutName: Json.string(json, 'workout_name'),
      durationMinutes: Json.integer(json, 'duration_minutes'),
      caloriesBurned: Json.integer(json, 'calories_burned'),
      completedAt: Json.date(json, 'completed_at'),
    );
  }

  final String id;
  final String? workoutId;
  final String workoutName;
  final int durationMinutes;
  final int caloriesBurned;
  final DateTime? completedAt;
}

abstract class ProgressRepository {
  Future<List<WeightEntry>> getWeightLog({int limit = 50, int offset = 0});

  Future<WeightEntry> logWeight(double weight, {String notes = ''});

  Future<List<Goal>> getGoals({int limit = 50, int offset = 0});

  Future<Goal> createGoal({
    required String title,
    String description = '',
    double targetValue = 0,
    String unit = '',
  });

  /// Sets the completion state explicitly (idempotent).
  Future<Goal> setGoalCompleted(String goalId, {required bool completed});

  Future<List<WorkoutSession>> getSessions({int limit = 50, int offset = 0});

  Future<WorkoutSession> logSession({
    String? workoutId,
    required String workoutName,
    required int durationMinutes,
    required int caloriesBurned,
  });
}
