// Profile > Language on the full app stack: System / Español / English,
// immediate apply, persistence across a restart, Accept-Language and
// routine data refresh.
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_http.dart' show ok;
import 'full_stack_test.dart' show FakeServer, Harness;
import 'stitch_screens_test.dart' show openTab;

Future<Harness> bootWith(
  WidgetTester t,
  FakeServer s,
  LanguageStore store, {
  required List<Locale> device,
}) async {
  final language = await LocaleController.load(
    store: store,
    deviceLocales: () => device,
  );
  final h = Harness(
    s,
    access: s.access,
    refresh: s.refresh,
    language: language,
  );
  await t.pumpWidget(h.build());
  await t.pumpAndSettle();
  return h;
}

Finder option(AppLanguage language) =>
    find.byKey(Key('language_${language.name}'));

/// Scrolls Profile until the option is fully visible, then selects it.
Future<void> chooseLanguage(WidgetTester t, AppLanguage language) async {
  await t.scrollUntilVisible(
    option(language),
    100,
    scrollable: find.byType(Scrollable).last,
  );
  // Tall at 3x text: bring the whole tile into view before tapping.
  await t.ensureVisible(option(language));
  await t.pumpAndSettle();
  await t.tap(option(language));
  await t.pumpAndSettle();
}

final _workouts = <Object>[
  {
    'id': 'w1',
    'name': 'Quick Cardio Blast',
    'description': '',
    'duration': 15,
    'difficulty': 'intermediate',
    'category': 'Cardio',
    'equipment': ['None'],
  },
];

void main() {
  testWidgets('System follows es-GT, then English applies immediately, '
      'refreshes routines and survives a restart', (t) async {
    final store = MemoryLanguageStore();
    final s = FakeServer()..workouts = _workouts;
    await bootWith(t, s, store, device: const [Locale('es', 'GT')]);

    // System (default) on an es-GT device: Spanish UI and requests.
    expect(find.text('Inicio'), findsWidgets);
    expect(s.languages.whereType<String>().toSet(), {'es'});

    // Load the routine catalog so there is locale-dependent data.
    await openTab(t, 'Rutinas');
    await openTab(t, 'Perfil');
    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Idioma del dispositivo (Español)'), findsOneWidget);
    final before = s.paths.length;

    await chooseLanguage(t, AppLanguage.en);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Device language (Español)'), findsOneWidget);
    expect(find.text('Profile'), findsWidgets);
    expect(store.value, AppLanguage.en);
    // Loaded routine data was fetched again, in English.
    expect(s.paths.sublist(before), contains('GET /api/v1/workouts'));
    expect(s.languages.sublist(before).toSet(), {'en'});

    // Restart: the explicit choice wins over the es-GT device.
    await t.pumpWidget(const SizedBox());
    await bootWith(t, s, store, device: const [Locale('es', 'GT')]);
    expect(find.text('Home'), findsWidgets);
    expect(s.languages.last, 'en');
  });

  testWidgets('Español on an English device; System returns to English', (
    t,
  ) async {
    final store = MemoryLanguageStore();
    final s = FakeServer();
    await bootWith(t, s, store, device: const [Locale('en', 'US')]);
    expect(find.text('Home'), findsWidgets);

    await openTab(t, 'Profile');
    await chooseLanguage(t, AppLanguage.es);
    expect(find.text('Perfil'), findsWidgets);
    expect(store.value, AppLanguage.es);

    await chooseLanguage(t, AppLanguage.system);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Device language (English)'), findsOneWidget);
    expect(store.value, AppLanguage.system);
  });

  testWidgets('device language change in System mode refetches an open '
      'routine detail', (t) async {
    var device = const [Locale('es', 'GT')];
    final language = LocaleController(
      store: MemoryLanguageStore(),
      deviceLocales: () => device,
    );
    final s = FakeServer()..workouts = _workouts;
    final detailLanguages = <String?>[];
    s.overrides['/workouts/w1'] = (o) {
      detailLanguages.add(o.headers['Accept-Language'] as String?);
      return ok(_workouts.single);
    };
    await t.pumpWidget(
      Harness(
        s,
        access: s.access,
        refresh: s.refresh,
        language: language,
      ).build(),
    );
    await t.pumpAndSettle();
    await openTab(t, 'Rutinas');
    await t.tap(find.text('Cardio exprés'));
    await t.pumpAndSettle();
    expect(detailLanguages, ['es']);

    device = const [Locale('en', 'US')];
    language.deviceLocalesChanged();
    await t.pumpAndSettle();
    expect(detailLanguages, ['es', 'en']);
    // The detail title follows the reloaded workout.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Quick Cardio Blast'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('unsupported device language falls back to English', (t) async {
    await bootWith(
      t,
      FakeServer(),
      MemoryLanguageStore(),
      device: const [Locale('fr', 'FR')],
    );
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('language options are accessible radio buttons', (t) async {
    final semantics = t.ensureSemantics();
    await bootWith(
      t,
      FakeServer(),
      MemoryLanguageStore(AppLanguage.es),
      device: const [Locale('en')],
    );
    await openTab(t, 'Perfil');
    await t.scrollUntilVisible(
      option(AppLanguage.en),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.semantics.byPredicate(
        (n) =>
            n.getSemanticsData().flagsCollection.isHeader &&
            n.label == 'Idioma',
      ),
      findsOne,
    );
    for (final (language, checked) in [
      (AppLanguage.system, false),
      (AppLanguage.es, true),
      (AppLanguage.en, false),
    ]) {
      expect(
        t.getSemantics(option(language)),
        isSemantics(
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: checked,
          hasTapAction: true,
        ),
      );
    }
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    for (final language in [AppLanguage.es, AppLanguage.en]) {
      testWidgets('options fit 320x640 at 3x text '
          '(${language.name}, ${brightness.name})', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 3;
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await bootWith(
          t,
          FakeServer(),
          MemoryLanguageStore(language),
          device: const [Locale('en')],
        );
        await openTab(t, language == AppLanguage.es ? 'Perfil' : 'Profile');
        for (final next in [
          AppLanguage.system,
          AppLanguage.es,
          AppLanguage.en,
        ]) {
          await chooseLanguage(t, next);
          expect(t.takeException(), isNull);
        }
        expect(find.text('Profile'), findsWidgets);
      });
    }
  }
}
