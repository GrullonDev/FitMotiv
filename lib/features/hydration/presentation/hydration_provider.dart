import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:flutter/foundation.dart';

class HydrationProvider extends ChangeNotifier implements UserScoped {
  HydrationProvider({required WaterRepository repository, this.dailyTarget = 8})
    : _repository = repository;

  final WaterRepository _repository;
  final int dailyTarget;

  int? _glasses;
  bool _isLoading = false;
  bool _isSaving = false;
  ApiException? _error;

  /// Bumped on sign-out; stale results are discarded (see ProgressProvider).
  int _generation = 0;

  /// Null until loaded successfully.
  int? get glasses => _glasses;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  ApiException? get error => _error;
  bool get goalReached => (_glasses ?? 0) >= dailyTarget;

  Future<void> ensureLoaded() async {
    if (_glasses == null && !_isLoading) await load();
  }

  Future<void> load() async {
    final generation = _generation;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final glasses = await _repository.getTodayGlasses();
      if (generation != _generation) return;
      _glasses = glasses;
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

  Future<void> addGlass() => _set((_glasses ?? 0) + 1);

  Future<void> removeGlass() async {
    final current = _glasses ?? 0;
    if (current > 0) await _set(current - 1);
  }

  Future<void> _set(int value) async {
    if (_isSaving) return;
    final generation = _generation;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final glasses = await _repository.setTodayGlasses(value);
      if (generation != _generation) return;
      _glasses = glasses;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      // Keep the last confirmed value; surface the failure.
      _error = e;
    } finally {
      if (generation == _generation) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  @override
  void resetForSignOut() {
    _generation++;
    _isLoading = false;
    _isSaving = false;
    _glasses = null;
    _error = null;
    notifyListeners();
  }
}
