// Bundled font licence on the Licenses page, and screen-reader semantics of
// the weight and goal form dialogs (full app stack with a fake server).
import 'package:fit_motiv/core/app/licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'full_stack_test.dart' show FakeServer;
import 'stitch_screens_test.dart' show boot, collapseProgressHeader, openTab;

void main() {
  tearDown(LicenseRegistry.reset);

  test('registers the bundled Montserrat OFL licence', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerAppLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final montserrat = entries
        .where((e) => e.packages.contains('Montserrat'))
        .toList();
    expect(montserrat, hasLength(1));
    final text = montserrat.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    expect(text, contains('Montserrat.Git Project Authors'));
  });

  for (final (locale, profile) in [
    (const Locale('en'), 'Profile'),
    (const Locale('es', 'GT'), 'Perfil'),
  ]) {
    testWidgets('Profile opens the Licenses page with Montserrat '
        '(${locale.languageCode})', (t) async {
      registerAppLicenses();
      await boot(t, FakeServer(), locale: locale);
      await openTab(t, profile);
      await t.scrollUntilVisible(
        find.byKey(const Key('open_licenses')),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await t.ensureVisible(find.byKey(const Key('open_licenses')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('open_licenses')));
      // LicensePage reads the registry and parses licences off the fake
      // clock, so let real time pass until the list replaces the spinner.
      for (
        var i = 0;
        i < 50 && find.text('Montserrat').evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(LicensePage), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Montserrat'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(LicensePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Montserrat'), findsOneWidget);
    });
  }

  for (final (locale, progress, goals, weightTitle, goalTitle) in [
    (const Locale('en'), 'Progress', 'Goals', 'Register Weight', 'New Goal'),
    (
      const Locale('es', 'GT'),
      'Progreso',
      'Metas',
      'Registrar Peso',
      'Nueva Meta',
    ),
  ]) {
    testWidgets('Progress: form titles are announced once, as headings '
        '(${locale.languageCode})', (t) async {
      final semantics = t.ensureSemantics();
      await boot(t, FakeServer(), locale: locale);
      await openTab(t, progress);
      await collapseProgressHeader(t);

      for (final (tab, open, title) in [
        (null, 'add_weight', weightTitle),
        (goals, 'add_goal', goalTitle),
      ]) {
        if (tab != null) {
          await t.tap(
            find.descendant(of: find.byType(TabBar), matching: find.text(tab)),
          );
          await t.pumpAndSettle();
          await collapseProgressHeader(t);
        }
        await t.tap(find.byKey(Key(open)));
        await t.pumpAndSettle();

        // Exactly one semantics node carries the title...
        expect(find.semantics.byLabel(title), findsOne);
        // ...and it is a heading that names the dialog route.
        expect(
          t.getSemantics(
            find.descendant(
              of: find.byType(Dialog),
              matching: find.text(title),
            ),
          ),
          isSemantics(label: title, isHeader: true, namesRoute: true),
        );
        // The dialog still scopes its own route for screen readers.
        expect(
          find.semantics.byPredicate(
            (node) => node.getSemanticsData().flagsCollection.scopesRoute,
          ),
          findsAtLeast(1),
        );

        Navigator.of(t.element(find.byType(Dialog))).pop();
        await t.pumpAndSettle();
      }
      semantics.dispose();
    });
  }
}
