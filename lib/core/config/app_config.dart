import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Runtime environment label.
enum AppEnvironment { dev, prod }

/// Single source of truth for client configuration.
///
/// Values come from compile-time `--dart-define`s (no `.env` assets are
/// bundled, so a clean checkout builds without secrets):
///
/// * `API_URL`  – server origin, e.g. `http://192.168.1.20:8080`. A trailing
///   `/` or `/api` is stripped; endpoints are requested as `/api/v1/...`.
/// * `APP_ENV`  – `dev` | `prod`. Falls back to the native flavor
///   (`--flavor dev|prod`, see `appFlavor`), then to the build mode.
/// * `HTTP_LOG` – `true` to log `METHOD path -> status` (never bodies,
///   headers or tokens). Ignored in release builds.
///
/// When `API_URL` is not provided, debug/profile builds default to the local
/// backend on port 8080: `10.0.2.2` on Android (emulator alias for the host)
/// and `localhost` elsewhere (iOS simulator, desktop). Release builds have no
/// default so a mis-configured build fails visibly instead of guessing.
@immutable
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.environment,
    required this.httpLogging,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 20),
  });

  /// Builds the configuration from `--dart-define` values.
  factory AppConfig.fromEnvironment({
    TargetPlatform? platform,
    bool isRelease = kReleaseMode,
  }) {
    return AppConfig.resolve(
      apiUrlDefine: const String.fromEnvironment('API_URL'),
      appEnvDefine: const String.fromEnvironment('APP_ENV').isNotEmpty
          ? const String.fromEnvironment('APP_ENV')
          : (appFlavor ?? ''),
      httpLogDefine: const bool.fromEnvironment('HTTP_LOG'),
      platform: platform ?? defaultTargetPlatform,
      isRelease: isRelease,
    );
  }

  /// Pure resolution logic, separated for testing.
  factory AppConfig.resolve({
    required String apiUrlDefine,
    required String appEnvDefine,
    required bool httpLogDefine,
    required TargetPlatform platform,
    required bool isRelease,
  }) {
    final environment = switch (appEnvDefine.trim().toLowerCase()) {
      'prod' || 'production' => AppEnvironment.prod,
      'dev' || 'development' => AppEnvironment.dev,
      _ => isRelease ? AppEnvironment.prod : AppEnvironment.dev,
    };

    final rawUrl = apiUrlDefine.trim();
    final String apiBaseUrl;
    if (rawUrl.isNotEmpty) {
      apiBaseUrl = normalizeOrigin(rawUrl);
    } else if (isRelease) {
      apiBaseUrl = '';
    } else {
      apiBaseUrl = defaultLocalOrigin(platform);
    }

    return AppConfig(
      apiBaseUrl: apiBaseUrl,
      environment: environment,
      httpLogging: httpLogDefine && !isRelease,
    );
  }

  /// Local backend default for the given platform (dev only).
  static String defaultLocalOrigin(TargetPlatform platform) {
    return platform == TargetPlatform.android
        ? 'http://10.0.2.2:8080'
        : 'http://localhost:8080';
  }

  /// Removes trailing slashes and a trailing `/api` segment.
  static String normalizeOrigin(String url) {
    var result = url.trim();
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    if (result.endsWith('/api')) {
      result = result.substring(0, result.length - 4);
    }
    return result;
  }

  /// Server origin (no `/api` suffix). Empty when not configured.
  final String apiBaseUrl;
  final AppEnvironment environment;
  final bool httpLogging;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  bool get isConfigured => apiBaseUrl.isNotEmpty;
  bool get isDevelopment => environment == AppEnvironment.dev;
}
