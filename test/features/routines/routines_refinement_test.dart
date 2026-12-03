// Routines (Stitch refinement): header avatar, rounded search, compact cards
// with green/amber level, "View workout" and large-text layouts.
import 'package:fit_motiv/features/routines/presentation/routine_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/full_stack_test.dart' show FakeServer;
import '../../app/shell_navigation_test.dart' show selectedTab;
import '../../app/stitch_screens_test.dart' show boot, openTab;
import '../../helpers/app_fonts.dart';

FakeServer routinesServer() => FakeServer()
  ..workouts = [
    {
      'id': 'w1',
      'name': 'Quick Cardio Blast',
      'description': 'Fast-paced cardio to raise your heart rate.',
      'duration': 15,
      'difficulty': 'intermediate',
      'category': 'Cardio',
      'equipment': ['None'],
    },
    {
      'id': 'w2',
      'name': 'Morning Yoga Flow',
      'description': 'Gentle mobility to start the day.',
      'duration': 20,
      'difficulty': 'beginner',
      'category': 'Flexibility',
      'equipment': ['Yoga mat'],
    },
  ];

/// Colour of [text] inside a routine card (the level chips share labels).
Color? textColor(WidgetTester t, String text) => t
    .widget<Text>(
      find
          .descendant(of: find.byType(RoutineCard), matching: find.text(text))
          .first,
    )
    .style
    ?.color;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('header avatar opens Profile', (t) async {
    await boot(t, routinesServer());
    await openTab(t, 'Routines');
    await t.tap(find.byKey(const Key('header_avatar')));
    await t.pumpAndSettle();
    expect(selectedTab(t), 3);
  });

  testWidgets('search field is a pill', (t) async {
    await boot(t, routinesServer());
    await openTab(t, 'Routines');
    final field = t.widget<TextField>(find.byKey(const Key('routine_search')));
    final border = field.decoration!.enabledBorder! as OutlineInputBorder;
    expect(border.borderRadius.topLeft.x, greaterThanOrEqualTo(100));
    // Same 3:1+ boundary colour as the theme's input border.
    final scheme = Theme.of(t.element(find.byType(TextField))).colorScheme;
    expect(border.borderSide.color, scheme.outline);
  });

  testWidgets('card: muted category and equipment, green beginner, amber '
      'intermediate, View workout opens the detail', (t) async {
    final semantics = t.ensureSemantics();
    await boot(t, routinesServer());
    await openTab(t, 'Routines');
    final scheme = Theme.of(
      t.element(find.byType(RoutineCard).first),
    ).colorScheme;
    expect(find.text('Cardio · No equipment'), findsOneWidget);
    expect(find.text('Flexibility · Yoga mat'), findsOneWidget);
    expect(textColor(t, 'Beginner'), scheme.secondary);
    expect(textColor(t, 'Intermediate'), scheme.tertiary);
    expect(find.byKey(const Key('routine_view')), findsNWidgets(2));
    expect(textColor(t, 'View workout'), scheme.primary);
    // One button per card, read with its action.
    expect(
      find.semantics.byPredicate(
        (n) =>
            n.getSemanticsData().flagsCollection.isButton &&
            n.label.contains('Quick Cardio Blast') &&
            n.label.contains('View workout'),
      ),
      findsOne,
    );
    // The action sits at the card's lower right.
    final card = find.byType(RoutineCard).first;
    final action = find.descendant(
      of: card,
      matching: find.byKey(const Key('routine_view')),
    );
    expect(
      t.getBottomRight(card).dx - t.getBottomRight(action).dx,
      lessThan(24),
    );
    await t.tap(action);
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Quick Cardio Blast'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    for (final (locale, tab) in const [
      (Locale('en'), 'Routines'),
      (Locale('es', 'GT'), 'Rutinas'),
    ]) {
      testWidgets('fits 320x640 at 3x text '
          '(${locale.languageCode}, ${brightness.name})', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 3;
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await boot(t, routinesServer(), locale: locale);
        await openTab(t, tab);
        expect(t.takeException(), isNull);
        final list = find.byType(CustomScrollView);
        final position = t
            .state<ScrollableState>(
              find
                  .descendant(of: list, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        while (position.pixels < position.maxScrollExtent) {
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
        }
        expect(
          t.getBottomLeft(find.byType(RoutineCard).last).dy,
          lessThanOrEqualTo(t.getTopLeft(find.byType(NavigationBar)).dy),
        );
        expect(t.takeException(), isNull);
      });
    }
  }
}
