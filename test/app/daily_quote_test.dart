// Home quote of the day on the full app stack: placement under the
// greeting, es-GT / English, manual language switch, same-day stability,
// local-midnight rollover on resume, offline backend and long text.
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/features/dashboard/domain/daily_quotes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_http.dart' show connectionError;
import 'full_stack_test.dart' show FakeServer, Harness;
import 'language_setting_test.dart' show chooseLanguage;
import 'stitch_screens_test.dart' show openTab;

final _workout = <String, Object>{
  'id': 'w1',
  'name': 'Quick Cardio Blast',
  'description': '',
  'duration': 15,
  'difficulty': 'beginner',
  'category': 'Cardio',
  'equipment': ['None'],
};

Future<(Harness, LocaleController)> bootAt(
  WidgetTester t,
  FakeServer s,
  DateTime Function() clock, {
  List<Locale> device = const [Locale('es', 'GT')],
  LanguageStore? store,
}) async {
  final language = await LocaleController.load(
    store: store ?? MemoryLanguageStore(),
    deviceLocales: () => device,
  );
  final h = Harness(
    s,
    access: s.access,
    refresh: s.refresh,
    language: language,
    clock: clock,
  );
  await t.pumpWidget(h.build());
  await t.pumpAndSettle();
  return (h, language);
}

Finder quoteText(DailyQuote q) => find.byKey(ValueKey('daily_quote_${q.id}'));

String shown(WidgetTester t, DailyQuote q) =>
    t.widget<Text>(quoteText(q)).data!;

Future<void> resume(WidgetTester t) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  FakeServer server() => FakeServer()
    ..workouts = [_workout]
    ..hasRandomWorkout = true;

  testWidgets('es-GT: Spanish quote between the greeting and the workout', (
    t,
  ) async {
    final now = DateTime(2026, 12, 2, 9);
    final today = DailyQuotes.forDate(now);
    await bootAt(t, server(), () => now);

    expect(shown(t, today), today.es);
    expect(find.text('Frase del Día'), findsOneWidget);
    final greeting = t.getRect(find.textContaining('Hola'));
    final card = t.getRect(find.byKey(const Key('daily_quote')));
    final workout = t.getRect(find.text('Entrenamiento del Día'));
    expect(card.top, greaterThan(greeting.bottom));
    expect(workout.top, greaterThan(card.bottom));
  });

  testWidgets('English device: English text of the same quote', (t) async {
    final now = DateTime(2026, 12, 2, 9);
    final today = DailyQuotes.forDate(now);
    await bootAt(t, server(), () => now, device: const [Locale('en', 'US')]);
    expect(shown(t, today), today.en);
    expect(find.text('Quote of the Day'), findsOneWidget);
  });

  testWidgets('manual language change shows the translation of today’s quote', (
    t,
  ) async {
    final now = DateTime(2026, 12, 2, 9);
    final today = DailyQuotes.forDate(now);
    await bootAt(t, server(), () => now);
    expect(shown(t, today), today.es);

    await openTab(t, 'Perfil');
    await chooseLanguage(t, AppLanguage.en);
    await openTab(t, 'Home');
    expect(shown(t, today), today.en);

    await openTab(t, 'Profile');
    await chooseLanguage(t, AppLanguage.es);
    await openTab(t, 'Inicio');
    expect(shown(t, today), today.es);
  });

  testWidgets('same day: stable across pull-to-refresh and a restart', (
    t,
  ) async {
    var now = DateTime(2026, 12, 2, 7);
    final today = DailyQuotes.forDate(now);
    final store = MemoryLanguageStore();
    final s = server();
    await bootAt(t, s, () => now, store: store);

    now = DateTime(2026, 12, 2, 13);
    await t.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await t.pumpAndSettle();
    expect(quoteText(today), findsOneWidget);

    now = DateTime(2026, 12, 2, 23, 59);
    await resume(t);
    expect(quoteText(today), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await bootAt(t, s, () => now, store: store);
    expect(quoteText(today), findsOneWidget);
  });

  testWidgets('returning to the foreground after local midnight shows the '
      'next quote', (t) async {
    var now = DateTime(2026, 12, 2, 23, 58);
    final today = DailyQuotes.forDate(now);
    final tomorrow = DailyQuotes.forDate(DateTime(2026, 12, 3));
    expect(tomorrow.id, isNot(today.id));
    await bootAt(t, server(), () => now);
    expect(shown(t, today), today.es);

    now = DateTime(2026, 12, 3, 0, 1);
    await resume(t);
    expect(quoteText(today), findsNothing);
    expect(shown(t, tomorrow), tomorrow.es);
  });

  testWidgets('backend unreachable: the bundled quote is still shown', (
    t,
  ) async {
    final now = DateTime(2026, 12, 2, 9);
    final today = DailyQuotes.forDate(now);
    final s = server();
    for (final path in ['/workouts/random', '/progress', '/nutrition']) {
      s.overrides[path] = (o) => connectionError(o);
    }
    s.overrides['/progress/weight'] = (o) => connectionError(o);
    s.overrides['/progress/goals'] = (o) => connectionError(o);
    s.overrides['/progress/sessions'] = (o) => connectionError(o);
    s.overrides['/nutrition/water/today'] = (o) => connectionError(o);
    await bootAt(t, s, () => now);
    expect(find.byKey(const Key('daily_quote')), findsOneWidget);
    expect(shown(t, today), today.es);
  });

  // The longest Spanish quote on a phone: the card stays compact and the
  // workout action is visible without scrolling.
  final longest = DailyQuotes.catalog.reduce(
    (a, b) => b.es.length > a.es.length ? b : a,
  );
  final longestDay = DateTime(
    2024,
    1,
    1 + DailyQuotes.catalog.indexOf(longest),
    9,
  );
  for (final brightness in Brightness.values) {
    testWidgets('longest Spanish quote fits; workout action on screen '
        '(${brightness.name})', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      expect(DailyQuotes.forDate(longestDay).id, longest.id);
      await bootAt(t, server(), () => longestDay);
      expect(t.takeException(), isNull);
      expect(shown(t, longest), longest.es);
      // Compact: the longest quote stays a short card (104 px today).
      final card = t.getRect(find.byKey(const Key('daily_quote')));
      expect(card.height, lessThanOrEqualTo(130));
      final action = t.getRect(find.byKey(const Key('home_open_workout')));
      final nav = t.getRect(find.byType(NavigationBar));
      expect(action.bottom, lessThanOrEqualTo(nav.top));
    });
  }

  testWidgets('quote card fits 320x640 at 3x text', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await bootAt(t, server(), () => longestDay);
    expect(t.takeException(), isNull);
    expect(shown(t, longest), longest.es);
  });

  testWidgets('quote card is read as its label, then the quote', (t) async {
    final semantics = t.ensureSemantics();
    final now = DateTime(2026, 12, 2, 9);
    final today = DailyQuotes.forDate(now);
    await bootAt(t, server(), () => now, device: const [Locale('en')]);
    // One announcement: the label, then the quote (decorative icon hidden).
    expect(
      t.getSemantics(find.text('Quote of the Day')).label,
      'Quote of the Day\n${today.en}',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('daily_quote')),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    semantics.dispose();
  });
}
