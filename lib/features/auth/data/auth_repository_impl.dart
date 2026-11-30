import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:fit_motiv/features/auth/data/auth_api_datasource.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/domain/user_profile.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthApiDatasource datasource,
    required TokenStorage tokenStorage,
  }) : _datasource = datasource,
       _tokenStorage = tokenStorage;

  final AuthApiDatasource _datasource;
  final TokenStorage _tokenStorage;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final data = await _datasource.login(email, password);
    final access = data['access_token'];
    final refresh = data['refresh_token'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      throw const ApiException(ApiErrorKind.invalidResponse);
    }
    await _tokenStorage.saveTokens(accessToken: access, refreshToken: refresh);
    try {
      return await currentUser();
    } on ApiException {
      // Do not keep a half-established session around.
      await _tokenStorage.clearTokens();
      rethrow;
    }
  }

  @override
  Future<String> register({
    required String email,
    required String password,
    required String fullName,
    String username = '',
  }) async {
    final data = await _datasource.register(
      email: email,
      password: password,
      fullName: fullName,
      username: username,
    );
    final message = data['message'];
    return message is String ? message : '';
  }

  @override
  Future<void> logout() async {
    try {
      final refresh = await _tokenStorage.getRefreshToken();
      if (await _tokenStorage.hasTokens()) {
        await _datasource.logout(refresh);
      }
    } on ApiException {
      // Server-side revocation is best effort; local logout always succeeds.
    } finally {
      await _tokenStorage.clearTokens();
    }
  }

  @override
  Future<UserProfile> currentUser() async {
    return UserProfile.fromJson(await _datasource.me());
  }

  @override
  Future<SessionCheck> validateSession() async {
    if (!await _tokenStorage.hasTokens()) {
      return const SessionCheck(SessionStatus.unauthenticated);
    }
    try {
      final profile = await currentUser();
      return SessionCheck(SessionStatus.authenticated, profile: profile);
    } on ApiException catch (error) {
      switch (error.kind) {
        case ApiErrorKind.unauthorized:
        case ApiErrorKind.forbidden:
        case ApiErrorKind.notFound:
          // The interceptor already tried a refresh; the session is invalid.
          await _tokenStorage.clearTokens();
          return SessionCheck(SessionStatus.unauthenticated, error: error);
        case ApiErrorKind.network:
        case ApiErrorKind.timeout:
        case ApiErrorKind.rateLimited:
        case ApiErrorKind.server:
        case ApiErrorKind.notConfigured:
        case ApiErrorKind.conflict:
        case ApiErrorKind.validation:
        case ApiErrorKind.invalidResponse:
        case ApiErrorKind.unknown:
          return SessionCheck(SessionStatus.unreachable, error: error);
      }
    }
  }
}
