import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:flutter/foundation.dart';

class ProgressProvider extends ChangeNotifier implements UserScoped {
  ProgressProvider({required ProgressRepository repository})
    : _repository = repository;

  final ProgressRepository _repository;

  List<WeightEntry> _weightLog = const [];
  List<Goal> _goals = const [];
  List<WorkoutSession> _sessions = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  ApiException? _error;

  /// Bumped on sign-out; results of calls started earlier are discarded so a
  /// request in flight at logout can never show one user's data to the next.
  int _generation = 0;

  List<WeightEntry> get weightLog => _weightLog;
  List<Goal> get goals => _goals;
  List<WorkoutSession> get sessions => _sessions;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  /// Error from the last load; mutations throw to their caller instead.
  ApiException? get error => _error;

  double? get latestWeight =>
      _weightLog.isEmpty ? null : _weightLog.first.weight;

  double? get weightChange {
    if (_weightLog.length < 2) return null;
    return _weightLog[0].weight - _weightLog[1].weight;
  }

  int get activeGoals => _goals.where((g) => !g.isCompleted).length;
  int get completedGoals => _goals.where((g) => g.isCompleted).length;
  int get totalSessions => _sessions.length;
  int get totalCalories =>
      _sessions.fold(0, (sum, s) => sum + s.caloriesBurned);

  Future<void> ensureLoaded() async {
    if (!_hasLoaded && !_isLoading) await load();
  }

  Future<void> load() async {
    final generation = _generation;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait<Object>([
        _repository.getWeightLog(),
        _repository.getGoals(),
        _repository.getSessions(),
      ]);
      if (generation != _generation) return;
      _weightLog = results[0] as List<WeightEntry>;
      _goals = results[1] as List<Goal>;
      _sessions = results[2] as List<WorkoutSession>;
      _hasLoaded = true;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      _error = e;
    } finally {
      if (generation == _generation) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Throws [ApiException] on failure so the caller can show it.
  Future<void> logWeight(double weight, {String notes = ''}) async {
    await _repository.logWeight(weight, notes: notes);
    await load();
  }

  Future<void> createGoal({
    required String title,
    String description = '',
    double targetValue = 0,
    String unit = '',
  }) async {
    await _repository.createGoal(
      title: title,
      description: description,
      targetValue: targetValue,
      unit: unit,
    );
    await load();
  }

  Future<void> setGoalCompleted(
    String goalId, {
    required bool completed,
  }) async {
    final generation = _generation;
    final updated = await _repository.setGoalCompleted(
      goalId,
      completed: completed,
    );
    if (generation != _generation) return;
    _goals = [for (final g in _goals) g.id == goalId ? updated : g];
    notifyListeners();
  }

  /// Called after a workout session was stored elsewhere.
  Future<void> refreshIfLoaded() async {
    if (_hasLoaded) await load();
  }

  @override
  void resetForSignOut() {
    _generation++;
    _isLoading = false;
    _weightLog = const [];
    _goals = const [];
    _sessions = const [];
    _hasLoaded = false;
    _error = null;
    notifyListeners();
  }
}
