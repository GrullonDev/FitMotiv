// Redesigned Home / Workouts / Progress screens on the full app stack with
// a fake HTTP server (see full_stack_test.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_http.dart' show ok;
import 'full_stack_test.dart' show FakeServer, Harness, err, page;

final _catalog = <Object>[
  {
    'id': 'w1',
    'name': 'Morning Cardio',
    'description': 'Wake up with a light run',
    'duration': 20,
    'difficulty': 'beginner',
    'category': 'cardio',
    'equipment': ['None'],
  },
  {
    'id': 'w2',
    'name': 'Fuerza Total',
    'description': 'Pesas para todo el cuerpo',
    'duration': 45,
    'difficulty': 'advanced',
    'category': 'strength',
    'equipment': ['Dumbbells'],
  },
  {
    'id': 'w3',
    'name': 'Core Crusher',
    'description': 'Abs and stability',
    'duration': 15,
    'difficulty': 'intermediate',
    'category': 'core',
    'equipment': ['Mat'],
  },
];

Future<void> openTab(WidgetTester t, String label) async {
  await t.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await t.pumpAndSettle();
}

Future<Harness> boot(
  WidgetTester t,
  FakeServer s, {
  Locale locale = const Locale('en'),
}) async {
  final h = Harness(s, access: s.access, refresh: s.refresh, locale: locale);
  await t.pumpWidget(h.build());
  await t.pumpAndSettle();
  return h;
}

/// Scrolls the Progress header fully out of view (outer view at its end,
/// tab list at its top) - the state where the pinned TabBar overlaps.
Future<void> collapseProgressHeader(WidgetTester t) async {
  final outer = t.state<ScrollableState>(
    find
        .descendant(
          of: find.byType(NestedScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  outer.position.jumpTo(outer.position.maxScrollExtent);
  await t.pumpAndSettle();
}

/// Opens a Progress form. On an empty Weight tab the button is inline in
/// the empty card (no FAB), so it may need scrolling into view first.
Future<void> tapAdd(WidgetTester t, String key) async {
  final button = find.byKey(Key(key));
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
  await t.pumpAndSettle();
}

String countText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('routines_count'))).data!;

void main() {
  // Lay out with the real Montserrat metrics (overflow checks below).
  setUpAll(loadAppFonts);

  testWidgets('Workouts: search, level filter, no results and clear', (
    t,
  ) async {
    final s = FakeServer()..workouts = _catalog;
    await boot(t, s);
    await openTab(t, 'Routines');
    expect(countText(t), '3 workouts');

    // Accent- and case-insensitive search across name/description/equipment.
    await t.enterText(find.byKey(const Key('routine_search')), 'PÉSAS');
    await t.pumpAndSettle();
    expect(countText(t), '1 workout');
    expect(find.text('Fuerza Total'), findsOneWidget);
    expect(find.text('Morning Cardio'), findsNothing);

    await t.enterText(find.byKey(const Key('routine_search')), 'dumbbells');
    await t.pumpAndSettle();
    expect(find.text('Fuerza Total'), findsOneWidget);

    // Clear search, then filter by level (client side).
    await t.enterText(find.byKey(const Key('routine_search')), '');
    await t.pumpAndSettle();
    expect(countText(t), '3 workouts');
    await t.tap(find.widgetWithText(ChoiceChip, 'Intermediate'));
    await t.pumpAndSettle();
    expect(countText(t), '1 workout');
    expect(find.text('Core Crusher'), findsOneWidget);

    // Level + search with no match -> no-results state with a working reset.
    await t.enterText(find.byKey(const Key('routine_search')), 'cardio');
    await t.pumpAndSettle();
    expect(find.text('No workouts match your search'), findsOneWidget);
    await t.tap(find.byKey(const Key('routines_clear_filters')));
    await t.pumpAndSettle();
    expect(countText(t), '3 workouts');
    expect(
      t
          .widget<TextField>(find.byKey(const Key('routine_search')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('Workouts: category chip asks the API for that category', (
    t,
  ) async {
    final s = FakeServer()..workouts = _catalog;
    final categories = <Object?>[];
    s.overrides['/workouts'] = (o) {
      final category = o.queryParameters['category'];
      categories.add(category);
      return page([
        for (final w in _catalog)
          if (category == null || (w as Map)['category'] == category) w,
      ]);
    };
    await boot(t, s);
    await openTab(t, 'Routines');
    categories.clear();
    await t.tap(find.widgetWithText(ChoiceChip, 'Strength'));
    await t.pumpAndSettle();
    expect(categories, ['strength']);
    expect(find.text('Fuerza Total'), findsOneWidget);
    expect(find.text('Morning Cardio'), findsNothing);

    // No match inside the category; "Clear filters" resets everything.
    await t.enterText(find.byKey(const Key('routine_search')), 'zzz');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('routines_clear_filters')));
    await t.pumpAndSettle();
    expect(categories.last, isNull);
    expect(find.text('Morning Cardio'), findsOneWidget);
    expect(find.text('Fuerza Total'), findsOneWidget);
  });

  testWidgets('Progress: first item stays below the pinned TabBar', (t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = FakeServer()
      ..weights = [
        for (var i = 0; i < 12; i++)
          {
            'id': 'w$i',
            'weight': 150.0 + i,
            'recorded_at': DateTime.now()
                .subtract(Duration(days: i))
                .toUtc()
                .toIso8601String(),
          },
      ]
      ..goals = [
        for (var i = 0; i < 12; i++)
          {
            'id': 'g$i',
            'title': 'Goal $i',
            'target_value': 10,
            'current_value': 1,
            'unit': 'km',
            'is_completed': false,
          },
      ];
    await boot(t, s);
    await openTab(t, 'Progress');
    final tabBar = find.byType(TabBar);
    // The tabs are visible without scrolling.
    expect(t.getRect(tabBar).bottom, lessThan(780));

    final inTabs = find.byType(TabBarView);
    Future<void> collapseAndCheck(Finder first) async {
      await collapseProgressHeader(t);
      final bar = t.getRect(tabBar);
      expect(bar.top, lessThanOrEqualTo(80), reason: 'header collapsed');
      expect(t.getRect(first).top, greaterThanOrEqualTo(bar.bottom));
    }

    await collapseAndCheck(
      find.descendant(of: inTabs, matching: find.text('150.0 lbs')),
    );
    await t.tap(find.text('Goals'));
    await t.pumpAndSettle();
    await collapseAndCheck(find.text('Goal 0'));
  });

  testWidgets('Progress: error state retries and refreshes (es, 3x text)', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    var fail = true;
    final s = FakeServer()
      ..weights = [
        {
          'id': 'x',
          'weight': 160.5,
          'recorded_at': DateTime.now().toUtc().toIso8601String(),
        },
      ];
    s.overrides['/progress/weight'] = (_) =>
        fail ? err(500, 'Internal server error') : page(s.weights);
    await boot(t, s, locale: const Locale('es', 'GT'));
    await openTab(t, 'Progreso');
    // At 3x the header is taller than the screen; collapse it.
    await collapseProgressHeader(t);
    expect(find.text('Reintentar'), findsOneWidget);
    // The error state must scroll, not overflow.
    await t.drag(find.byType(TabBarView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    // Compact FAB with large text, disabled until data loads.
    expect(
      t
          .widget<FloatingActionButton>(find.byKey(const Key('add_weight')))
          .onPressed,
      isNull,
    );

    fail = false;
    await t.scrollUntilVisible(
      find.text('Reintentar'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(TabBarView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(find.text('Reintentar'), findsNothing);
    // The overview returns to the header after a successful load.
    await collapseProgressHeader(t);
    expect(
      find.descendant(
        of: find.byType(TabBarView),
        matching: find.text('160.5 lb'),
      ),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('Progress: weight and goal dialogs fit at 3x text (es)', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final s = FakeServer();
    final posted = <String, Object?>{};
    final now = DateTime.now().toUtc().toIso8601String();
    s.overrides['/progress/weight'] = (o) {
      if (o.method != 'POST') return page(s.weights);
      posted['weight'] = o.data;
      final entry = {'id': 'n1', ...(o.data as Map), 'recorded_at': now};
      s.weights = [entry];
      return ok(entry);
    };
    s.overrides['/progress/goals'] = (o) {
      if (o.method != 'POST') return page(s.goals);
      posted['goal'] = o.data;
      final goal = {
        'id': 'n2',
        ...(o.data as Map),
        'current_value': 0,
        'is_completed': false,
      };
      s.goals = [goal];
      return ok(goal);
    };
    await boot(t, s, locale: const Locale('es', 'GT'));
    await openTab(t, 'Progreso');
    await collapseProgressHeader(t);

    Future<void> scrollToAndTap(Finder target) async {
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tapAdd(t, 'add_weight');
    expect(t.takeException(), isNull);
    await t.enterText(find.byKey(const Key('weight_field')), '158,4');
    await scrollToAndTap(find.byKey(const Key('weight_save')));
    expect((posted['weight'] as Map)['weight'], 158.4);
    expect(find.byType(SnackBar), findsOneWidget);
    // Let the confirmation snackbar close before using the FAB again.
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();

    await collapseProgressHeader(t);
    await t.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text('Metas')),
    );
    await t.pumpAndSettle();
    await tapAdd(t, 'add_goal');
    expect(t.takeException(), isNull);
    await t.enterText(find.byKey(const Key('goal_title')), 'Correr 5 km');
    await scrollToAndTap(find.byKey(const Key('goal_save')));
    expect((posted['goal'] as Map)['title'], 'Correr 5 km');
    expect(t.takeException(), isNull);
  });

  for (final (locale, progress, goals) in [
    (const Locale('es', 'GT'), 'Progreso', 'Metas'),
    (const Locale('en'), 'Progress', 'Goals'),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Progress: forms stay usable at 3x text with the keyboard open '
        '(${locale.languageCode}, ${brightness.name})',
        (t) async {
          t.view.physicalSize = const Size(320, 640);
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = 3;
          t.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          await boot(t, FakeServer(), locale: locale);
          await openTab(t, progress);
          await collapseProgressHeader(t);

          for (final (tab, open, save, fieldCount) in [
            (null, 'add_weight', 'weight_save', 2),
            (goals, 'add_goal', 'goal_save', 4),
          ]) {
            if (tab != null) {
              await t.tap(
                find.descendant(
                  of: find.byType(TabBar),
                  matching: find.text(tab),
                ),
              );
              await t.pumpAndSettle();
              await collapseProgressHeader(t);
            }
            await tapAdd(t, open);
            // Keyboard open: 300 of the 640 px are covered.
            t.view.viewInsets = const FakeViewPadding(bottom: 300);
            await t.pumpAndSettle();

            final dialog = find.byType(Dialog);
            expect(
              MediaQuery.textScalerOf(t.element(dialog)).scale(10),
              30,
              reason: 'text scaling is preserved',
            );
            expect(t.getRect(dialog.last).bottom, lessThanOrEqualTo(640));
            // Submit empty first: validation messages make the form taller.
            final saveButton = find.byKey(Key(save));
            await t.ensureVisible(saveButton);
            await t.pumpAndSettle();
            await t.tap(saveButton);
            await t.pumpAndSettle();

            final fields = find.descendant(
              of: dialog,
              matching: find.byType(TextFormField),
            );
            expect(fields, findsNWidgets(fieldCount));
            for (var i = 0; i < fieldCount; i++) {
              await t.ensureVisible(fields.at(i));
              await t.pumpAndSettle();
              expect(fields.at(i).hitTestable(), findsOneWidget);
              expect(
                t.getRect(fields.at(i)).bottom,
                lessThanOrEqualTo(640 - 300),
                reason: 'field $i is above the keyboard',
              );
            }
            await t.ensureVisible(saveButton);
            await t.pumpAndSettle();
            expect(saveButton.hitTestable(), findsOneWidget);
            expect(t.getRect(saveButton).bottom, lessThanOrEqualTo(340));
            expect(t.takeException(), isNull);

            Navigator.of(t.element(dialog)).pop();
            t.view.resetViewInsets();
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Progress: pull-to-refresh reloads on every tab', (t) async {
    final s = FakeServer();
    await boot(t, s);
    await openTab(t, 'Progress');
    for (final tab in ['Weight', 'Goals', 'Sessions']) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
      s.paths.clear();
      await t.fling(find.byType(TabBarView), const Offset(0, 500), 1500);
      await t.pumpAndSettle();
      expect(
        s.paths,
        contains('GET /api/v1/progress/weight'),
        reason: 'refresh on $tab',
      );
    }
  });

  testWidgets('Home: next workout opens its detail', (t) async {
    final s = FakeServer()
      ..workouts = _catalog
      ..hasRandomWorkout = true;
    s.overrides['/workouts/w1'] = (_) =>
        ok({..._catalog.first as Map, 'exercises': <Object>[]});
    await boot(t, s);
    expect(find.text('Morning Cardio'), findsOneWidget);
    await t.tap(find.byKey(const Key('home_open_workout')));
    await t.pumpAndSettle();
    expect(find.text('This workout has no exercises yet.'), findsOneWidget);
  });

  testWidgets('Progress: weekly summary, goal toggle persists to the API', (
    t,
  ) async {
    final now = DateTime.now();
    final s = FakeServer()
      ..sessions = [
        {
          'id': 's1',
          'workout_name': 'Morning Cardio',
          'duration_minutes': 25,
          'calories_burned': 120,
          'completed_at': now.toUtc().toIso8601String(),
        },
      ]
      ..goals = [
        {
          'id': 'g1',
          'title': 'Run 10 km',
          'target_value': 10,
          'current_value': 4,
          'unit': 'km',
          'is_completed': false,
        },
      ];
    Object? patched;
    s.overrides['/progress/goals/g1'] = (o) {
      patched = o.data;
      return ok({
        'id': 'g1',
        'title': 'Run 10 km',
        'target_value': 10,
        'current_value': 4,
        'unit': 'km',
        'is_completed': true,
      });
    };
    await boot(t, s);
    await openTab(t, 'Progress');
    expect(
      t.widget<Text>(find.byKey(const Key('progress_week_summary'))).data,
      '1 workout · 25 active min',
    );
    expect(find.text('0 of 1'), findsOneWidget);
    await t.tap(find.text('Goals'));
    await t.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await t.tap(find.byType(Checkbox));
    await t.pumpAndSettle();
    expect(patched, isNotNull);
    expect(find.text('1 of 1'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('es', 'GT')]) {
    testWidgets(
      'no overflow at 320 dp and 200% text (${locale.toLanguageTag()})',
      (t) async {
        t.view.physicalSize = const Size(320, 720);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final s = FakeServer()
          ..workouts = _catalog
          ..hasRandomWorkout = true
          ..glasses = 3
          ..weights = [
            {
              'id': 'x',
              'weight': 160.5,
              'recorded_at': DateTime.now().toUtc().toIso8601String(),
            },
          ];
        await boot(t, s, locale: locale);
        final es = locale.languageCode == 'es';
        // Home: scroll through everything.
        await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
        await t.pumpAndSettle();
        await openTab(t, es ? 'Rutinas' : 'Routines');
        await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
        await t.pumpAndSettle();
        await openTab(t, es ? 'Progreso' : 'Progress');
        await collapseProgressHeader(t);
        for (final tab
            in es
                ? ['Peso', 'Metas', 'Sesiones']
                : ['Weight', 'Goals', 'Sessions']) {
          await t.tap(
            find.descendant(of: find.byType(TabBar), matching: find.text(tab)),
          );
          await t.pumpAndSettle();
          await t.drag(find.byType(TabBarView), const Offset(0, -3000));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
      },
    );
  }
}
