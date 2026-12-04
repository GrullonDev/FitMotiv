// Progress (Stitch refinement): header avatar, coral segmented tabs that
// keep their state, empty Weight card with an inline button (no FAB) and
// the FAB once there are records.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/full_stack_test.dart' show FakeServer, page;
import '../../app/shell_navigation_test.dart' show selectedTab;
import '../../app/stitch_screens_test.dart'
    show boot, collapseProgressHeader, openTab, tapAdd;
import '../../helpers/app_fonts.dart';
import '../../helpers/fake_http.dart' show ok;

Finder segment(String label) =>
    find.descendant(of: find.byType(TabBar), matching: find.text(label));

void main() {
  setUpAll(loadAppFonts);

  testWidgets('header avatar opens Profile', (t) async {
    await boot(t, FakeServer());
    await openTab(t, 'Progress');
    await t.tap(find.byKey(const Key('header_avatar')));
    await t.pumpAndSettle();
    expect(selectedTab(t), 3);
  });

  testWidgets('segmented tabs: coral pill indicator, selected semantics and '
      'state kept across shell tabs', (t) async {
    final semantics = t.ensureSemantics();
    await boot(t, FakeServer());
    await openTab(t, 'Progress');
    final bar = t.widget<TabBar>(find.byType(TabBar));
    final scheme = Theme.of(t.element(find.byType(TabBar))).colorScheme;
    expect((bar.indicator! as ShapeDecoration).color, scheme.primary);
    expect(bar.labelColor, scheme.onPrimary);
    expect(bar.dividerHeight, 0);

    await t.tap(segment('Goals'));
    await t.pumpAndSettle();
    expect(
      t.getSemantics(segment('Goals')),
      isSemantics(label: 'Goals\nTab 2 of 3', isSelected: true),
    );
    // Leaving and returning to Progress keeps the Goals segment.
    await openTab(t, 'Home');
    await openTab(t, 'Progress');
    expect(find.byKey(const Key('add_goal')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('empty Weight: outlined card with an inline Register Weight '
      'button and no FAB; the FAB returns once there is a record', (t) async {
    final s = FakeServer();
    s.overrides['/progress/weight'] = (o) {
      if (o.method != 'POST') return page(s.weights);
      final entry = {
        'id': 'n1',
        ...(o.data as Map),
        'recorded_at': '2026-12-02T10:00:00Z',
      };
      s.weights = [entry];
      return ok(entry);
    };
    await boot(t, s);
    await openTab(t, 'Progress');
    final card = find.byKey(const Key('weight_empty'));
    expect(card, findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(
      find.descendant(of: card, matching: find.byKey(const Key('add_weight'))),
      findsOneWidget,
    );
    expect(find.text('No weight records'), findsOneWidget);

    await tapAdd(t, 'add_weight');
    await t.enterText(find.byKey(const Key('weight_field')), '160');
    await t.tap(find.byKey(const Key('weight_save')));
    await t.pumpAndSettle();
    expect(card, findsNothing);
    expect(find.text('160.0 lbs'), findsWidgets);
    expect(
      t.widget<FloatingActionButton>(find.byKey(const Key('add_weight'))),
      isNotNull,
    );
  });

  for (final brightness in Brightness.values) {
    for (final (locale, tab) in const [
      (Locale('en'), 'Progress'),
      (Locale('es', 'GT'), 'Progreso'),
    ]) {
      testWidgets('empty Weight button reachable at 320x640 and 3x text '
          '(${locale.languageCode}, ${brightness.name})', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 3;
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        await boot(t, FakeServer(), locale: locale);
        await openTab(t, tab);
        await collapseProgressHeader(t);
        expect(t.takeException(), isNull);
        await tapAdd(t, 'add_weight');
        expect(find.byType(Dialog), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }
}
