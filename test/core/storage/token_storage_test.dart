import 'dart:async';

import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-written fake of the plugin; deletes can be held open.
class _GatedSecureStorage implements FlutterSecureStorage {
  final Map<String, String> values = {};
  Completer<void>? deleteGate;
  int reads = 0;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    reads++;
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    await deleteGate?.future;
    values.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('persists and reads back through the plugin', () async {
    final plugin = _GatedSecureStorage();
    await SecureTokenStorage(
      storage: plugin,
    ).saveTokens(accessToken: 'a', refreshToken: 'r');

    final fresh = SecureTokenStorage(storage: plugin);
    expect(await fresh.getAccessToken(), 'a');
    expect(await fresh.getRefreshToken(), 'r');
    expect(await fresh.hasTokens(), isTrue);
  });

  test('a read during a pending clear never re-caches the old token', () async {
    final plugin = _GatedSecureStorage()
      ..values.addAll({'access_token': 'old-a', 'refresh_token': 'old-r'});
    final storage = SecureTokenStorage(storage: plugin);
    plugin.deleteGate = Completer<void>();

    final clearing = storage.clearTokens();
    // Plugin still holds the old values while the deletes are blocked.
    final accessRead = storage.getAccessToken();
    final refreshRead = storage.getRefreshToken();
    await Future<void>.delayed(Duration.zero);
    plugin.deleteGate!.complete();
    await clearing;

    expect(await accessRead, isNull);
    expect(await refreshRead, isNull);
    expect(await storage.hasTokens(), isFalse);
  });

  test('save after clear wins over a stale in-flight read', () async {
    final plugin = _GatedSecureStorage()..values['access_token'] = 'old';
    final storage = SecureTokenStorage(storage: plugin);
    plugin.deleteGate = Completer<void>();

    final clearing = storage.clearTokens();
    final read = storage.getAccessToken();
    final saving = storage.saveTokens(accessToken: 'new', refreshToken: 'r2');
    plugin.deleteGate!.complete();
    await Future.wait([clearing, saving]);

    expect(await read, 'new');
    expect(await storage.getAccessToken(), 'new');
    expect(plugin.values['access_token'], 'new');
  });
}
