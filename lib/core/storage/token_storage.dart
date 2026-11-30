import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the JWT pair. Implementations must never log token values.
abstract class TokenStorage {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });

  Future<String?> getAccessToken();

  Future<String?> getRefreshToken();

  Future<void> clearTokens();

  Future<bool> hasTokens() async {
    final access = await getAccessToken();
    final refresh = await getRefreshToken();
    return (access != null && access.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }
}

/// [TokenStorage] backed by the platform keychain/keystore.
///
/// All platform calls run one at a time (in call order) and the in-memory
/// cache is updated synchronously when save/clear is called. A read that
/// starts while a clear is pending therefore waits for the deletes and can
/// never re-cache the old token.
class SecureTokenStorage extends TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage _storage;

  String? _cachedAccessToken;
  String? _cachedRefreshToken;

  /// Bumped on every save/clear; a read only caches if nothing changed.
  int _epoch = 0;
  Future<void> _queue = Future<void>.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    _epoch++;
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    return _serialized(() async {
      await _storage.write(key: _accessTokenKey, value: accessToken);
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    });
  }

  @override
  Future<String?> getAccessToken() => _read(
    _accessTokenKey,
    () => _cachedAccessToken,
    (value) => _cachedAccessToken = value,
  );

  @override
  Future<String?> getRefreshToken() => _read(
    _refreshTokenKey,
    () => _cachedRefreshToken,
    (value) => _cachedRefreshToken = value,
  );

  Future<String?> _read(
    String key,
    String? Function() cached,
    void Function(String?) cache,
  ) async {
    final hit = cached();
    if (hit != null) return hit;
    final epoch = _epoch;
    final value = await _serialized(() => _storage.read(key: key));
    if (epoch != _epoch) return cached();
    cache(value);
    return value;
  }

  @override
  Future<void> clearTokens() {
    _epoch++;
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    return _serialized(() async {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    });
  }
}

/// Volatile [TokenStorage], used by tests and tooling.
class InMemoryTokenStorage extends TokenStorage {
  InMemoryTokenStorage({this.accessToken, this.refreshToken});

  String? accessToken;
  String? refreshToken;
  int clearCount = 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> clearTokens() async {
    clearCount++;
    accessToken = null;
    refreshToken = null;
  }
}
