import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';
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

  DailyQuote? _quote;
  Workout? _workoutOfTheDay;
  bool _isLoading = false;
  bool _hasLoaded = false;
  ApiException? _workoutError;
  int _generation = 0;

  /// Today's quote; the screen shows it in the current app language.
  DailyQuote? get quote => _quote;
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
    // Bundled and chosen by local date: shown at once, even offline.
    _quote = _quotes.today();
    notifyListeners();
    Workout? workout;
    ApiException? workoutError;
    try {
      workout = await _workouts.getWorkoutOfTheDay();
    } on ApiException catch (e) {
      workoutError = e;
    }
    // Discard results of a load started before sign-out or superseded by a
    // language change.
    if (generation != _generation) return;
    _workoutOfTheDay = workout;
    _workoutError = workoutError;
    _hasLoaded = true;
    _isLoading = false;
    notifyListeners();
  }

  /// Picks the quote for the current local day, e.g. when the app returns
  /// to the foreground after midnight. Nothing happens before the first load
  /// or when the day has not changed.
  void refreshQuoteForToday() {
    final current = _quote;
    if (current == null) return;
    final today = _quotes.today();
    if (today.id == current.id) return;
    _quote = today;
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
