// Home (Stitch refinement): header avatar opens Profile, compact hydration
// status with the real ratio, See all, and large-text layouts.
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/full_stack_test.dart' show FakeServer, Harness;
import '../../app/shell_navigation_test.dart' show selectedTab;
import '../../helpers/app_fonts.dart';

FakeServer homeServer({int glasses = 3}) => FakeServer()
  ..hasRandomWorkout = true
  ..glasses = glasses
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
  ];

Future<void> boot(
  WidgetTester t,
  FakeServer s, {
  Locale locale = const Locale('en'),
}) async {
  await t.pumpWidget(
    Harness(s, access: s.access, refresh: s.refresh, locale: locale).build(),
  );
  await t.pumpAndSettle();
}

/// Colors of the hydration segments, in order.
List<Color?> segmentColors(WidgetTester t) => t
    .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
    .map((c) => (c.decoration as BoxDecoration?)?.color)
    .toList();

void main() {
  setUpAll(loadAppFonts);

  testWidgets('header: date, greeting and an Open profile avatar button', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await boot(t, homeServer());
    final avatar = find.byKey(const Key('header_avatar'));
    expect(
      t.getSemantics(avatar),
      isSemantics(label: 'Open profile', isButton: true, hasTapAction: true),
    );
    // Greeting and avatar share the top row.
    expect(
      (t.getCenter(avatar).dy - t.getCenter(find.text('Hello, Qa!')).dy).abs(),
      lessThan(40),
    );
    await t.tap(avatar);
    await t.pumpAndSettle();
    expect(selectedTab(t), 3);
    semantics.dispose();
  });

  testWidgets('hydration status shows the share of the goal', (t) async {
    await boot(t, homeServer());
    expect(find.text('38% of daily goal'), findsOneWidget);
    await t.tap(find.byKey(const Key('water_add')));
    await t.pumpAndSettle();
    expect(find.text('50% of daily goal'), findsOneWidget);
    expect(find.text('4 of 8 glasses'), findsOneWidget);
  });

  testWidgets('over the goal: every segment filled and the real ratio', (
    t,
  ) async {
    await boot(t, homeServer(glasses: 10), locale: const Locale('es', 'GT'));
    // es formats percentages with a (non-breaking) space: "125 %".
    expect(
      find.textContaining(RegExp(r'^125\s?% de la meta diaria$')),
      findsOneWidget,
    );
    expect(find.text('10 de 8 vasos'), findsOneWidget);
    final colors = segmentColors(t);
    expect(colors, hasLength(8));
    expect(colors.toSet(), hasLength(1));
    expect(find.text('¡Meta alcanzada! Mantente hidratado.'), findsOneWidget);
  });

  testWidgets('See all opens Progress', (t) async {
    await boot(t, homeServer());
    await t.scrollUntilVisible(
      find.text('See all'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('See all'));
    await t.pumpAndSettle();
    expect(selectedTab(t), 2);
  });

  for (final brightness in Brightness.values) {
    for (final locale in const [Locale('en'), Locale('es', 'GT')]) {
      testWidgets('fits 320x640 at 3x text '
          '(${locale.languageCode}, ${brightness.name})', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 3;
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await boot(t, homeServer(), locale: locale);
        expect(t.takeException(), isNull);
        final list = find.byType(Scrollable).first;
        for (final key in const [
          'header_avatar',
          'daily_quote',
          'home_open_workout',
          'water_add',
          'water_status',
        ]) {
          await t.scrollUntilVisible(
            find.byKey(Key(key)),
            100,
            scrollable: list,
          );
        }
        // The last progress card ends above the navigation bar.
        // Lazy lists refine their extent as they lay out: jump until stable.
        final position = t.state<ScrollableState>(list).position;
        while (position.pixels < position.maxScrollExtent) {
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
        }
        final lastTile = find.byType(StatTile).last;
        expect(
          t.getBottomLeft(lastTile).dy,
          lessThanOrEqualTo(t.getTopLeft(find.byType(NavigationBar)).dy),
        );
        expect(t.takeException(), isNull);
      });
    }
  }
}
