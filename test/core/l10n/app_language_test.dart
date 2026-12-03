// App language preference: resolution, persistence and Accept-Language.
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/network/accept_language_interceptor.dart';
import 'package:fit_motiv/core/network/dio_factory.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_http.dart';

Locale resolveSystem(List<Locale> device) =>
    LocaleController.resolve(AppLanguage.system, device);

void main() {
  group('system mode resolution', () {
    for (final (device, expected) in [
      (const [Locale('es', 'GT')], 'es'),
      (const [Locale('es', 'MX')], 'es'),
      (const [Locale('es', 'ES')], 'es'),
      (
        const [Locale.fromSubtags(languageCode: 'es', countryCode: '419')],
        'es',
      ),
      (const [Locale('es')], 'es'),
      (const [Locale('en', 'US')], 'en'),
      (const [Locale('en', 'GB')], 'en'),
      (const [Locale('fr', 'FR')], 'en'),
      (const [Locale('pt', 'BR')], 'en'),
      (const <Locale>[], 'en'),
      // First supported language in the device's preference list wins.
      (const [Locale('fr'), Locale('es', 'GT'), Locale('en')], 'es'),
      (const [Locale('de'), Locale('en', 'AU'), Locale('es')], 'en'),
    ]) {
      test('$device -> $expected', () {
        final resolved = resolveSystem(device);
        expect(resolved, Locale(expected));
        expect(resolved.countryCode, isNull);
      });
    }

    test('explicit choices ignore the device', () {
      const device = [Locale('fr')];
      expect(
        LocaleController.resolve(AppLanguage.es, device),
        const Locale('es'),
      );
      expect(
        LocaleController.resolve(AppLanguage.en, device),
        const Locale('en'),
      );
    });
  });

  group('LocaleController', () {
    test('defaults to system when nothing is saved', () async {
      final c = await LocaleController.load(
        store: MemoryLanguageStore(),
        deviceLocales: () => const [Locale('es', 'GT')],
      );
      expect(c.language, AppLanguage.system);
      expect(c.locale, const Locale('es'));
      expect(c.languageTag, 'es');
    });

    test('restores a saved explicit choice', () async {
      final c = await LocaleController.load(
        store: MemoryLanguageStore(AppLanguage.en),
        deviceLocales: () => const [Locale('es', 'GT')],
      );
      expect(c.language, AppLanguage.en);
      expect(c.locale, const Locale('en'));
    });

    test('an unreadable store falls back to system', () async {
      final c = await LocaleController.load(
        store: _ThrowingStore(),
        deviceLocales: () => const [Locale('es')],
      );
      expect(c.language, AppLanguage.system);
      expect(c.locale, const Locale('es'));
    });

    test('setLanguage applies immediately and persists', () async {
      final store = MemoryLanguageStore();
      final c = LocaleController(
        store: store,
        deviceLocales: () => const [Locale('es', 'GT')],
      );
      var notified = 0;
      var localeChanges = 0;
      c.addListener(() => notified++);
      c.localeChanges.addListener(() => localeChanges++);

      final pending = c.setLanguage(AppLanguage.en);
      // Applied synchronously, before the write completes.
      expect(c.locale, const Locale('en'));
      await pending;
      expect(store.value, AppLanguage.en);
      expect((notified, localeChanges), (1, 1));

      // Same language again: saved, no change events.
      await c.setLanguage(AppLanguage.en);
      expect((notified, localeChanges), (1, 1));

      // System resolves to es: locale changes.
      await c.setLanguage(AppLanguage.system);
      expect(c.locale, const Locale('es'));
      expect(store.value, AppLanguage.system);
      expect((notified, localeChanges), (2, 2));

      // Explicit es while the device is es: selection changes, locale not.
      await c.setLanguage(AppLanguage.es);
      expect((notified, localeChanges), (3, 2));
    });

    test('a failed save still applies the language for the session', () async {
      final c = LocaleController(
        store: _ThrowingStore(),
        deviceLocales: () => const [Locale('en')],
      );
      expect(await c.setLanguage(AppLanguage.es), isFalse);
      expect(c.language, AppLanguage.es);
      expect(c.locale, const Locale('es'));
      expect(await c.setLanguage(AppLanguage.en), isFalse);
      expect(c.locale, const Locale('en'));
    });

    test('a successful save returns true', () async {
      final c = LocaleController(store: MemoryLanguageStore());
      expect(await c.setLanguage(AppLanguage.en), isTrue);
    });

    test('system mode follows device language changes', () {
      var device = const [Locale('es', 'GT')];
      final c = LocaleController(
        store: MemoryLanguageStore(),
        deviceLocales: () => device,
      );
      var localeChanges = 0;
      c.localeChanges.addListener(() => localeChanges++);

      device = const [Locale('en', 'US')];
      c.deviceLocalesChanged();
      expect(c.locale, const Locale('en'));
      expect(localeChanges, 1);
      expect(c.systemLocale, const Locale('en'));
    });

    test('explicit mode ignores device language changes', () async {
      var device = const [Locale('en', 'US')];
      final c = LocaleController(
        store: MemoryLanguageStore(),
        language: AppLanguage.es,
        deviceLocales: () => device,
      );
      var localeChanges = 0;
      c.localeChanges.addListener(() => localeChanges++);
      device = const [Locale('fr')];
      c.deviceLocalesChanged();
      expect(c.locale, const Locale('es'));
      expect(localeChanges, 0);
    });
  });

  group('SharedPreferencesLanguageStore', () {
    test('round-trips the choice across instances (restart)', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await SharedPreferencesLanguageStore().read(), isNull);
      await SharedPreferencesLanguageStore().write(AppLanguage.es);
      final restarted = await LocaleController.load(
        store: SharedPreferencesLanguageStore(),
        deviceLocales: () => const [Locale('en', 'US')],
      );
      expect(restarted.language, AppLanguage.es);
      expect(restarted.locale, const Locale('es'));
    });

    test('ignores unknown stored values', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesLanguageStore.key: 'klingon',
      });
      expect(await SharedPreferencesLanguageStore().read(), isNull);
    });
  });

  group('Accept-Language', () {
    test('createDio sends the current resolved language per request', () async {
      final c = LocaleController(
        store: MemoryLanguageStore(),
        deviceLocales: () => const [Locale('es', 'GT')],
      );
      final dio = createDio(
        config: const AppConfig(
          apiBaseUrl: 'http://api.test',
          environment: AppEnvironment.prod,
          httpLogging: false,
        ),
        tokenStorage: InMemoryTokenStorage(),
        languageTag: () => c.languageTag,
      );
      final adapter = FakeHttpAdapter((_) async => jsonBody(200, {'ok': true}));
      dio.httpClientAdapter = adapter;

      await dio.get<Object>('/api/v1/workouts');
      await c.setLanguage(AppLanguage.en);
      await dio.get<Object>('/api/v1/workouts');

      expect(
        adapter.requests.map(
          (r) => r.headers[AcceptLanguageInterceptor.header],
        ),
        ['es', 'en'],
      );
    });
  });
}

class _ThrowingStore implements LanguageStore {
  @override
  Future<AppLanguage?> read() => Future.error(StateError('corrupt'));

  @override
  Future<void> write(AppLanguage language) =>
      Future.error(StateError('disk full'));
}
