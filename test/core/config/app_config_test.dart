import 'package:fit_motiv/core/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

AppConfig resolve({
  String url = '',
  String env = '',
  bool log = false,
  TargetPlatform platform = TargetPlatform.iOS,
  bool release = false,
}) {
  return AppConfig.resolve(
    apiUrlDefine: url,
    appEnvDefine: env,
    httpLogDefine: log,
    platform: platform,
    isRelease: release,
  );
}

void main() {
  test('debug defaults: Android emulator uses 10.0.2.2', () {
    expect(
      resolve(platform: TargetPlatform.android).apiBaseUrl,
      'http://10.0.2.2:8080',
    );
  });

  test('debug defaults: iOS simulator and desktop use localhost', () {
    expect(resolve().apiBaseUrl, 'http://localhost:8080');
    expect(
      resolve(platform: TargetPlatform.macOS).apiBaseUrl,
      'http://localhost:8080',
    );
  });

  test('API_URL wins and is normalized to an origin', () {
    expect(
      resolve(url: 'http://10.0.0.5:8080/').apiBaseUrl,
      'http://10.0.0.5:8080',
    );
    expect(
      resolve(url: 'https://api.example.com/api', release: true).apiBaseUrl,
      'https://api.example.com',
    );
  });

  test('release without API_URL is not configured (no guessing)', () {
    final config = resolve(release: true);
    expect(config.isConfigured, isFalse);
    expect(config.environment, AppEnvironment.prod);
  });

  test('HTTP logging is never enabled in release', () {
    expect(resolve(log: true).httpLogging, isTrue);
    expect(
      resolve(log: true, release: true, url: 'https://x').httpLogging,
      isFalse,
    );
  });

  test('APP_ENV overrides the default environment', () {
    expect(resolve(env: 'prod').environment, AppEnvironment.prod);
    expect(resolve(env: 'dev', release: true).environment, AppEnvironment.dev);
  });
}
