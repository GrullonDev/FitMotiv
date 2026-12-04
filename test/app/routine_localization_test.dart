// Built-in routine content in Spanish and English on the full app stack:
// list, search, filters, detail, player, session history and a language
// switch while the catalog is loading.
import 'dart:async';

import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_http.dart' show ok;
import 'full_stack_test.dart' show FakeServer, Harness, page;
import 'language_setting_test.dart' show bootWith, chooseLanguage;
import 'stitch_screens_test.dart' show countText, openTab;

/// Two built-in workouts as the API serves them (English) and one
/// user-created workout whose text must never change.
final _catalog = <Map<String, Object?>>[
  {
    'id': 'b1',
    'user_id': null,
    'name': 'Quick Cardio Blast',
    'description': 'Get your heart pumping with this high-intensity workout.',
    'duration': 15,
    'difficulty': 'Intermediate',
    'category': 'Cardio',
    'equipment': ['None'],
  },
  {
    'id': 'b2',
    'user_id': null,
    'name': 'Strength Builder',
    'description':
        'Build lean muscle with this focused strength training session.',
    'duration': 30,
    'difficulty': 'Beginner',
    'category': 'Strength',
    'equipment': ['Dumbbells'],
  },
  {
    'id': 'u1',
    'user_id': 'someone',
    'name': 'Yoga Flow',
    'description': 'My own stretching notes',
    'duration': 10,
    'difficulty': 'Beginner',
    'category': 'Flexibility',
    'equipment': ['Yoga Mat'],
  },
];

final _detail = {
  ..._catalog.first,
  'exercises': [
    {
      'id': 'e1',
      'name': 'Jumping Jacks',
      'description': 'Full-body warm-up at a steady pace.',
      'category': 'Cardio',
      'seconds': 30,
      'reps': null,
      'rest_seconds': 0,
      'sort_order': 1,
    },
    {
      'id': 'e2',
      'name': 'Burpees',
      'description': 'Squat, kick back to plank, push-up, jump up.',
      'category': 'Cardio',
      'seconds': null,
      'reps': 10,
      'rest_seconds': 0,
      'sort_order': 2,
    },
  ],
};

FakeServer _server() {
  final s = FakeServer()..workouts = _catalog;
  s.overrides['/workouts/b1'] = (_) => ok(_detail);
  return s;
}

Future<void> _search(WidgetTester t, String query) async {
  await t.enterText(find.byKey(const Key('routine_search')), query);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('es-GT: Spanish list, search in both languages, stable '
      'category and level filters', (t) async {
    final s = _server();
    final categories = <Object?>[];
    s.overrides['/workouts'] = (o) {
      final category = o.queryParameters['category'];
      categories.add(category);
      return page([
        for (final w in _catalog)
          if (category == null || w['category'] == category) w,
      ]);
    };
    await bootWith(
      t,
      s,
      MemoryLanguageStore(),
      device: const [Locale('es', 'GT')],
    );
    await openTab(t, 'Rutinas');

    expect(find.text('Cardio exprés'), findsOneWidget);
    expect(find.text('Constructor de fuerza'), findsOneWidget);
    expect(
      find.text(
        'Acelera tu corazón con este entrenamiento de alta intensidad.',
      ),
      findsOneWidget,
    );
    // Category and equipment share one muted line on the card.
    expect(find.text('Fuerza · Mancuernas'), findsOneWidget);
    expect(find.text('Quick Cardio Blast'), findsNothing);

    // Search matches the Spanish and the English (API) text.
    for (final (query, match) in [
      ('cardio expres', 'Cardio exprés'),
      ('quick cardio', 'Cardio exprés'),
      ('MANCUERNAS', 'Constructor de fuerza'),
      ('dumbbells', 'Constructor de fuerza'),
      // User-created text is left alone (no "Yoga fluido").
      ('stretching', 'Yoga Flow'),
    ]) {
      await _search(t, query);
      expect(countText(t), '1 entrenamiento', reason: query);
      expect(find.text(match), findsOneWidget, reason: query);
    }
    await _search(t, '');

    // Level chip filters on the API's difficulty identifier.
    await t.tap(find.widgetWithText(ChoiceChip, 'Intermedio'));
    await t.pumpAndSettle();
    expect(countText(t), '1 entrenamiento');
    expect(find.text('Cardio exprés'), findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, 'Cualquier nivel'));
    await t.pumpAndSettle();

    // Category chip sends the stable identifier, not the Spanish label.
    categories.clear();
    await t.tap(find.widgetWithText(ChoiceChip, 'Fuerza'));
    await t.pumpAndSettle();
    expect(categories, ['Strength']);
    expect(find.text('Constructor de fuerza'), findsOneWidget);
    expect(find.text('Cardio exprés'), findsNothing);
  });

  testWidgets('detail and player in Spanish, then English after switching '
      'in Profile', (t) async {
    final s = _server();
    await bootWith(
      t,
      s,
      MemoryLanguageStore(),
      device: const [Locale('es', 'GT')],
    );
    await openTab(t, 'Rutinas');
    await t.tap(find.text('Cardio exprés'));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Cardio exprés'),
      ),
      findsOneWidget,
    );
    expect(find.text('Saltos de tijera'), findsOneWidget);
    expect(find.text('Burpees'), findsOneWidget);
    expect(
      find.text('Calentamiento de cuerpo completo a ritmo constante.'),
      findsOneWidget,
    );

    await t.tap(find.byKey(const Key('start_workout')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(
      t.widget<Text>(find.byKey(const Key('player_title'))).data,
      'Saltos de tijera',
    );
    // pageBack() looks for the English tooltip; tap the back button instead.
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Salir'));
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();

    await openTab(t, 'Perfil');
    await chooseLanguage(t, AppLanguage.en);
    await openTab(t, 'Routines');
    expect(find.text('Quick Cardio Blast'), findsOneWidget);
    expect(find.text('Strength · Dumbbells'), findsOneWidget);
    expect(find.text('Cardio exprés'), findsNothing);
    await t.tap(find.text('Quick Cardio Blast'));
    await t.pumpAndSettle();
    expect(find.text('Jumping Jacks'), findsOneWidget);
  });

  testWidgets('session history shows catalog names in the app language and '
      'leaves other names as stored', (t) async {
    final s = _server()
      ..sessions = [
        {
          'id': 's1',
          'workout_id': 'b1',
          'workout_name': 'Quick Cardio Blast',
          'duration_minutes': 15,
          'calories_burned': 120,
          'completed_at': '2026-12-01T10:00:00Z',
        },
        {
          'id': 's2',
          'workout_id': null,
          'workout_name': 'Evening walk',
          'duration_minutes': 30,
          'calories_burned': 90,
          'completed_at': '2026-11-30T10:00:00Z',
        },
      ];
    final language = await LocaleController.load(
      store: MemoryLanguageStore(),
      deviceLocales: () => const [Locale('es', 'GT')],
    );
    await t.pumpWidget(
      Harness(
        s,
        access: s.access,
        refresh: s.refresh,
        language: language,
      ).build(),
    );
    await t.pumpAndSettle();
    await openTab(t, 'Progreso');
    await t.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text('Sesiones')),
    );
    await t.pumpAndSettle();
    expect(find.text('Cardio exprés'), findsOneWidget);
    expect(find.text('Evening walk'), findsOneWidget);

    await language.setLanguage(AppLanguage.en);
    await t.pumpAndSettle();
    expect(find.text('Quick Cardio Blast'), findsOneWidget);
    expect(find.text('Evening walk'), findsOneWidget);
  });

  testWidgets('switching language while the catalog loads shows only the new '
      'language', (t) async {
    final s = _server();
    final pending = <(String?, Completer<void>)>[];
    s.overrides['/workouts'] = (o) async {
      final gate = Completer<void>();
      pending.add((o.headers['Accept-Language'] as String?, gate));
      await gate.future;
      return page(_catalog);
    };
    final language = await LocaleController.load(
      store: MemoryLanguageStore(),
      deviceLocales: () => const [Locale('es', 'GT')],
    );
    await t.pumpWidget(
      Harness(
        s,
        access: s.access,
        refresh: s.refresh,
        language: language,
      ).build(),
    );
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    // The catalog request is in flight, in Spanish.
    expect(pending.map((p) => p.$1), everyElement('es'));
    expect(pending, isNotEmpty);
    final spanish = pending.length;

    // Language changes before the Spanish response arrives.
    await language.setLanguage(AppLanguage.en);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(pending.sublist(spanish).map((p) => p.$1), contains('en'));

    // English answers first, then the stale Spanish responses land.
    for (final (_, gate) in pending.sublist(spanish)) {
      gate.complete();
    }
    await t.pump();
    for (final (_, gate) in pending.sublist(0, spanish)) {
      gate.complete();
    }
    await t.pumpAndSettle();
    await openTab(t, 'Routines');
    expect(find.text('Quick Cardio Blast'), findsOneWidget);
    expect(find.text('Strength Builder'), findsOneWidget);
    expect(find.text('Cardio exprés'), findsNothing);
    expect(find.text('Constructor de fuerza'), findsNothing);
  });
}
