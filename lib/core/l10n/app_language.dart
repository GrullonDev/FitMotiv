import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's language choice in Profile.
enum AppLanguage {
  /// Follow the device language (default).
  system,
  es,
  en;

  static AppLanguage? tryParse(String? value) {
    for (final language in values) {
      if (language.name == value) return language;
    }
    return null;
  }
}

/// Persists the [AppLanguage] choice.
abstract class LanguageStore {
  Future<AppLanguage?> read();
  Future<void> write(AppLanguage language);
}

class SharedPreferencesLanguageStore implements LanguageStore {
  static const key = 'app_language';

  @override
  Future<AppLanguage?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return AppLanguage.tryParse(prefs.getString(key));
  }

  @override
  Future<void> write(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, language.name);
  }
}

/// Keeps the choice for the lifetime of the object (tests).
class MemoryLanguageStore implements LanguageStore {
  MemoryLanguageStore([this.value]);

  AppLanguage? value;

  @override
  Future<AppLanguage?> read() async => value;

  @override
  Future<void> write(AppLanguage language) async => value = language;
}

/// Single source of the app's resolved locale: the UI ([locale] drives
/// `MaterialApp.locale`, so formatting follows it too) and API requests
/// (`Accept-Language`, see `AcceptLanguageInterceptor`).
class LocaleController extends ChangeNotifier {
  LocaleController({
    required LanguageStore store,
    AppLanguage language = AppLanguage.system,
    List<Locale> Function()? deviceLocales,
  }) : _store = store,
       _language = language,
       _deviceLocales =
           deviceLocales ?? (() => PlatformDispatcher.instance.locales) {
    _locale = resolve(_language, _deviceLocales());
  }

  /// Reads the saved choice; [AppLanguage.system] when nothing is saved.
  static Future<LocaleController> load({
    required LanguageStore store,
    List<Locale> Function()? deviceLocales,
  }) async {
    AppLanguage? saved;
    try {
      saved = await store.read();
    } on Object {
      // Unreadable preferences: follow the device.
    }
    return LocaleController(
      store: store,
      language: saved ?? AppLanguage.system,
      deviceLocales: deviceLocales,
    );
  }

  static const supported = [Locale('es'), Locale('en')];
  static const fallback = Locale('en');

  final LanguageStore _store;
  final List<Locale> Function() _deviceLocales;
  AppLanguage _language;
  late Locale _locale;

  AppLanguage get language => _language;

  /// Language-only locale (`es` or `en`): es-GT and other Spanish variants
  /// resolve to `es`, English variants to `en`.
  Locale get locale => _locale;

  /// Value for the `Accept-Language` header.
  String get languageTag => _locale.languageCode;

  /// The language the device would give in [AppLanguage.system] mode.
  Locale get systemLocale => resolve(AppLanguage.system, _deviceLocales());

  /// In system mode, the first supported language in the device's
  /// preference list wins; no supported language falls back to English.
  static Locale resolve(AppLanguage language, List<Locale> deviceLocales) {
    switch (language) {
      case AppLanguage.es:
        return const Locale('es');
      case AppLanguage.en:
        return const Locale('en');
      case AppLanguage.system:
        for (final device in deviceLocales) {
          for (final candidate in supported) {
            if (device.languageCode.toLowerCase() == candidate.languageCode) {
              return candidate;
            }
          }
        }
        return fallback;
    }
  }

  /// Applies [language] immediately and saves it. Returns false when it
  /// could not be saved: the choice still applies for this session.
  Future<bool> setLanguage(AppLanguage language) async {
    if (language != _language) {
      _language = language;
      _update();
    }
    try {
      await _store.write(language);
      return true;
    } on Object {
      return false;
    }
  }

  /// Call when the device languages change. Listeners are notified even in
  /// explicit mode, since Profile shows the device language under System.
  void deviceLocalesChanged() => _update();

  void _update() {
    final resolved = resolve(_language, _deviceLocales());
    final localeChanged = resolved != _locale;
    _locale = resolved;
    // Listeners also show the selected option, so notify on every change.
    notifyListeners();
    if (localeChanged) _localeChanged.fire();
  }

  final _localeChanged = _Notifier();

  /// Fires only when [locale] changes (not when, e.g., "System" is picked
  /// and it resolves to the language already in use).
  Listenable get localeChanges => _localeChanged;

  @override
  void dispose() {
    _localeChanged.dispose();
    super.dispose();
  }
}

class _Notifier extends ChangeNotifier {
  void fire() => notifyListeners();
}
