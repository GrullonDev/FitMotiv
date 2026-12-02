import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/domain/user_profile.dart';
import 'package:flutter/foundation.dart';

/// App-wide authentication state.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthRepository repository}) : _repository = repository;

  final AuthRepository _repository;

  UserProfile? _profile;
  bool _isBusy = false;
  bool _isLoggingOut = false;
  Object? _error;

  /// Bumped on logout/expiry so a profile request in flight cannot
  /// resurrect the previous user's profile.
  int _generation = 0;

  UserProfile? get profile => _profile;
  bool get isAuthenticated => _profile != null;
  bool get isBusy => _isBusy;

  /// True while a user-initiated logout runs; session-expiry events raised
  /// during it are not shown as "session expired".
  bool get isLoggingOut => _isLoggingOut;

  /// Last error (usually an [ApiException]); null when the last call worked.
  Object? get error => _error;

  Future<SessionCheck> checkSession() async {
    final generation = _generation;
    final result = await _repository.validateSession();
    if (generation == _generation) {
      _profile = result.profile;
      notifyListeners();
    }
    return result;
  }

  Future<bool> login(String email, String password) {
    return _run(() async {
      _profile = await _repository.login(email: email, password: password);
    });
  }

  /// Returns true when the account was created.
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String username = '',
  }) {
    return _run(() async {
      await _repository.register(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
      );
    });
  }

  Future<void> logout() async {
    _generation++;
    _isBusy = true;
    _isLoggingOut = true;
    notifyListeners();
    try {
      await _repository.logout();
    } finally {
      _generation++;
      _profile = null;
      _isBusy = false;
      _isLoggingOut = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    final generation = _generation;
    try {
      final profile = await _repository.currentUser();
      if (generation != _generation) return;
      _profile = profile;
      _error = null;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      _error = e;
    }
    notifyListeners();
  }

  /// Called when the refresh token was rejected (tokens already cleared).
  void onSessionExpired() {
    _generation++;
    _profile = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      _error = e;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
