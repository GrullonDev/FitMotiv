import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:flutter/foundation.dart';

/// Dashboard-only data: quote and workout of the day.
class DashboardProvider extends ChangeNotifier implements UserScoped {
  DashboardProvider({
    required QuoteRepository quotes,
    required WorkoutRepository workouts,
  }) : _quotes = quotes,
       _workouts = workouts;

  final QuoteRepository _quotes;
  final WorkoutRepository _workouts;

  Quote? _quote;
  Workout? _workoutOfTheDay;
  bool _isLoading = false;
  bool _hasLoaded = false;
  ApiException? _workoutError;
  int _generation = 0;

  Quote? get quote => _quote;
  Workout? get workoutOfTheDay => _workoutOfTheDay;
  bool get isLoading => _isLoading;
  ApiException? get workoutError => _workoutError;

  Future<void> ensureLoaded() async {
    if (!_hasLoaded && !_isLoading) await load();
  }

  Future<void> load() async {
    final generation = _generation;
    _isLoading = true;
    _workoutError = null;
    notifyListeners();
    final quoteFuture = _quotes.getDailyQuote();
    Workout? workout;
    ApiException? workoutError;
    try {
      workout = await _workouts.getWorkoutOfTheDay();
    } on ApiException catch (e) {
      workoutError = e;
    }
    final quote = await quoteFuture;
    // Discard results of a load started before sign-out or superseded by a
    // language change.
    if (generation != _generation) return;
    _workoutOfTheDay = workout;
    _workoutError = workoutError;
    _quote = quote;
    _hasLoaded = true;
    _isLoading = false;
    notifyListeners();
  }

  /// Reloads after a language change; a load still in flight for the
  /// previous language is discarded. Nothing happens before the first load.
  Future<void> refreshForLocale() async {
    if (!_hasLoaded && !_isLoading) return;
    _generation++;
    await load();
  }

  @override
  void resetForSignOut() {
    _generation++;
    _quote = null;
    _workoutOfTheDay = null;
    _workoutError = null;
    _hasLoaded = false;
    _isLoading = false;
    notifyListeners();
  }
}
