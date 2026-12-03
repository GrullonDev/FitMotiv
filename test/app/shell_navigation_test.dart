// Home shell: Android Back returns to Home from the other tabs, and the
// shared header avatar is a labelled button.
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'full_stack_test.dart' show FakeServer, Harness;
import 'stitch_screens_test.dart' show openTab;

int selectedTab(WidgetTester t) =>
    t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  testWidgets('Back on Routines, Progress or Profile returns to Home', (
    t,
  ) async {
    final s = FakeServer();
    await t.pumpWidget(
      Harness(s, access: s.access, refresh: s.refresh).build(),
    );
    await t.pumpAndSettle();
    for (final tab in ['Routines', 'Progress', 'Profile']) {
      await openTab(t, tab);
      expect(selectedTab(t), isNot(0));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(selectedTab(t), 0, reason: 'Back from $tab');
    }
  });

  testWidgets('InitialsAvatar: decorative without onTap, a named 48 dp '
      'button with it', (t) async {
    final semantics = t.ensureSemantics();
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const InitialsAvatar(key: Key('plain'), initials: 'QB'),
              InitialsAvatar(
                key: const Key('button'),
                initials: 'QB',
                semanticLabel: 'Open profile',
                onTap: () => taps++,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('QB'), findsNothing);
    expect(
      t.getSemantics(find.byKey(const Key('button'))),
      isSemantics(label: 'Open profile', isButton: true, hasTapAction: true),
    );
    expect(t.getSize(find.byKey(const Key('button'))), const Size(48, 48));
    await t.tap(find.byKey(const Key('button')));
    expect(taps, 1);
    semantics.dispose();
  });
}
