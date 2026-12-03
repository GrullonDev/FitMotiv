import 'dart:async';

import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:flutter/foundation.dart';

enum WorkoutPhase { exercise, rest, completed }

enum SaveState { idle, saving, saved, failed }

/// Drives the workout player: per-exercise countdown (time-based exercises),
/// rest periods, pause/resume, and persisting the finished session.
class WorkoutSessionController extends ChangeNotifier {
  WorkoutSessionController({
    required this.workout,
    required ProgressRepository progress,
    this.defaultRestSeconds = 15,
    this.caloriesPerMinute = 5,
  }) : _progress = progress,
       assert(workout.exercises.isNotEmpty);

  final Workout workout;
  final ProgressRepository _progress;
  final int defaultRestSeconds;
  final int caloriesPerMinute;

  Timer? _timer;
  int _index = 0;
  int _remaining = 0;
  int _phaseTotal = 0;
  int _elapsedSeconds = 0;
  bool _paused = false;
  bool _started = false;
  WorkoutPhase _phase = WorkoutPhase.exercise;
  SaveState _saveState = SaveState.idle;
  ApiException? _saveError;
  bool _disposed = false;

  List<Exercise> get exercises => workout.exercises;
  int get index => _index;
  Exercise get current => exercises[_index];
  Exercise? get next =>
      _index + 1 < exercises.length ? exercises[_index + 1] : null;
  int get remainingSeconds => _remaining;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isPaused => _paused;
  bool get isStarted => _started;
  WorkoutPhase get phase => _phase;
  SaveState get saveState => _saveState;
  ApiException? get saveError => _saveError;

  /// Countdown progress in [0, 1] for the current phase (1 = full).
  double get phaseProgress => _phaseTotal == 0 ? 0 : _remaining / _phaseTotal;
  double get overallProgress =>
      _phase == WorkoutPhase.completed ? 1 : _index / exercises.length;

  /// Whole minutes, at least 1 once the workout has finished.
  int get durationMinutes {
    final minutes = (_elapsedSeconds / 60).ceil();
    return minutes < 1 ? 1 : minutes;
  }

  /// Rough estimate shown to the user as such.
  int get estimatedCalories => durationMinutes * caloriesPerMinute;

  void start() {
    if (_started) return;
    _started = true;
    _enterExercise(0);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void togglePause() {
    if (_phase == WorkoutPhase.completed) return;
    _paused = !_paused;
    notifyListeners();
  }

  /// Completes the current exercise (or skips the rest period).
  void advance() {
    if (_phase == WorkoutPhase.completed) return;
    if (_phase == WorkoutPhase.rest || next == null) {
      if (next == null) {
        _complete();
      } else {
        _enterExercise(_index + 1);
      }
      return;
    }
    final rest = current.restSeconds ?? defaultRestSeconds;
    if (rest <= 0) {
      _enterExercise(_index + 1);
      return;
    }
    _phase = WorkoutPhase.rest;
    _remaining = rest;
    _phaseTotal = rest;
    notifyListeners();
  }

  void previous() {
    if (_phase == WorkoutPhase.completed || _index == 0) return;
    _enterExercise(_index - 1);
  }

  /// Persists the session; can be retried after a failure.
  Future<void> saveSession() async {
    if (_saveState == SaveState.saving || _saveState == SaveState.saved) {
      return;
    }
    _saveState = SaveState.saving;
    _saveError = null;
    notifyListeners();
    try {
      await _progress.logSession(
        workoutId: workout.id.isEmpty ? null : workout.id,
        workoutName: workout.sourceName,
        durationMinutes: durationMinutes,
        caloriesBurned: estimatedCalories,
      );
      _saveState = SaveState.saved;
    } on ApiException catch (e) {
      _saveState = SaveState.failed;
      _saveError = e;
    }
    notifyListeners();
  }

  @override
  void notifyListeners() {
    // The screen may be gone (e.g. session expired) while a save completes.
    if (!_disposed) super.notifyListeners();
  }

  void _enterExercise(int index) {
    _index = index;
    _phase = WorkoutPhase.exercise;
    final seconds = current.isTimeBased ? current.seconds! : 0;
    _remaining = seconds;
    _phaseTotal = seconds;
    notifyListeners();
  }

  void _tick() {
    if (_paused || _phase == WorkoutPhase.completed) return;
    _elapsedSeconds++;
    final counting =
        _phase == WorkoutPhase.rest ||
        (_phase == WorkoutPhase.exercise && current.isTimeBased);
    if (counting) {
      if (_remaining > 1) {
        _remaining--;
      } else {
        _remaining = 0;
        advance();
        return;
      }
    }
    notifyListeners();
  }

  void _complete() {
    _phase = WorkoutPhase.completed;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
    unawaited(saveSession());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
