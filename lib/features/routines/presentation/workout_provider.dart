import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:flutter/foundation.dart';

class WorkoutProvider extends ChangeNotifier implements UserScoped {
  WorkoutProvider({required WorkoutRepository repository})
    : _repository = repository;

  final WorkoutRepository _repository;

  List<Workout> _workouts = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  ApiException? _error;
  String? _category;
  int _generation = 0;

  List<Workout> get workouts => _workouts;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  ApiException? get error => _error;
  String? get category => _category;

  /// Categories present in the unfiltered catalog.
  final Set<String> _knownCategories = {};
  List<String> get categories => _knownCategories.toList()..sort();

  Future<void> ensureLoaded() async {
    if (!_hasLoaded && !_isLoading) await load();
  }

  Future<void> load({String? category}) async {
    // Each load (and sign-out) starts a new generation, so a slower earlier
    // response can never overwrite a later category selection.
    final generation = ++_generation;
    _category = category;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final workouts = await _repository.getWorkouts(category: category);
      // Discard results of a load superseded by a later load or sign-out.
      if (generation != _generation) return;
      _workouts = workouts;
      if (category == null) {
        _knownCategories
          ..clear()
          ..addAll(_workouts.map((w) => w.category).where((c) => c.isNotEmpty));
      }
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

  /// Reloads the catalog after a language change (same category filter).
  /// A new load bumps the generation, so responses still in flight for the
  /// previous language are discarded. Nothing happens before the first load.
  Future<void> refreshForLocale() async {
    if (!_hasLoaded && !_isLoading) return;
    await load(category: _category);
  }

  @override
  void resetForSignOut() {
    _generation++;
    _workouts = const [];
    _knownCategories.clear();
    _category = null;
    _hasLoaded = false;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  Future<Workout> loadDetail(String id) => _repository.getWorkout(id);
}
