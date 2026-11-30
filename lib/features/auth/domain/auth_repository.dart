import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/auth/domain/user_profile.dart';

/// Outcome of validating the stored session against the API.
enum SessionStatus {
  /// Tokens are valid (possibly after a refresh); [SessionCheck.profile] set.
  authenticated,

  /// No tokens, or the server rejected them (tokens are cleared).
  unauthenticated,

  /// Tokens exist but the API could not be reached; tokens are kept.
  unreachable,
}

class SessionCheck {
  const SessionCheck(this.status, {this.profile, this.error});

  final SessionStatus status;
  final UserProfile? profile;
  final ApiException? error;
}

abstract class AuthRepository {
  /// Authenticates and persists the token pair. Returns the profile.
  Future<UserProfile> login({required String email, required String password});

  /// Creates an account. Returns the server message. Does not log in.
  Future<String> register({
    required String email,
    required String password,
    required String fullName,
    String username = '',
  });

  /// Revokes the refresh token server-side (best effort) and always clears
  /// local tokens.
  Future<void> logout();

  Future<UserProfile> currentUser();

  /// Validates stored tokens with `GET /api/v1/users/me`.
  Future<SessionCheck> validateSession();
}
