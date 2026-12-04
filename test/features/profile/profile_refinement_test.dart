// Profile refinement (Stitch): warm glow, centered identity, compact account
// card, inline language rows, licenses + version card and a full-width
// outlined logout pill, on the full app stack.
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/full_stack_test.dart' show FakeServer, Harness, tapLogout;
import '../../app/stitch_screens_test.dart' show openTab;
import '../../helpers/fake_http.dart' show ok;
import 'app_version_test.dart' show mockPackage;

const _longName = 'María Fernanda de los Ángeles Castañeda Villagrán';

FakeServer _server({String name = 'Ana López', String username = 'anafit'}) =>
    FakeServer()
      ..overrides['/users/me'] = (o) => ok({
        'id': 'u1',
        'email': 'ana.lopez@example.com',
        'full_name': name,
        'username': username,
      });

Future<void> _boot(
  WidgetTester t,
  FakeServer s, {
  AppLanguage language = AppLanguage.en,
  List<Locale> device = const [Locale('en')],
}) async {
  mockPackage(version: '1.4.2', buildNumber: '37');
  final controller = LocaleController(
    store: MemoryLanguageStore(language),
    language: language,
    deviceLocales: () => device,
  );
  await t.pumpWidget(
    Harness(
      s,
      access: s.access,
      refresh: s.refresh,
      language: controller,
    ).build(),
  );
  await t.pumpAndSettle();
  await openTab(t, language == AppLanguage.es ? 'Perfil' : 'Profile');
}

Finder _inProfile(Finder f) =>
    find.descendant(of: find.byKey(const Key('profile_list')), matching: f);

Future<void> _show(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(
    f,
    100,
    scrollable: _inProfile(find.byType(Scrollable)).first,
  );
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('identity: glow, centered coral initials, bold name and a '
      'muted handle line', (t) async {
    await _boot(t, _server());
    final scheme = Theme.of(t.element(find.byType(ListView).last)).colorScheme;

    final glow = find.ancestor(
      of: find.byKey(const Key('profile_list')),
      matching: find.byType(TopGlow),
    );
    expect(glow, findsOneWidget);

    final avatar = find.byKey(const Key('profile_avatar'));
    final list = t.getRect(find.byKey(const Key('profile_list')));
    expect(t.getCenter(avatar).dx, closeTo(list.center.dx, 1));
    expect(
      find.descendant(of: avatar, matching: find.text('AL')),
      findsOneWidget,
    );
    final circle = t.widget<Container>(
      find.descendant(of: avatar, matching: find.byType(Container)).first,
    );
    expect((circle.decoration! as BoxDecoration).color, scheme.primary);

    final name = t.widget<Text>(find.byKey(const Key('profile_name')));
    expect(name.data, 'Ana López');
    expect(name.style?.fontWeight, FontWeight.w700);

    final handle = t.widget<Text>(find.byKey(const Key('profile_handle')));
    expect(handle.data, '@anafit · ana.lopez@example.com');
    expect(handle.style?.color, scheme.onSurfaceVariant);
  });

  testWidgets('screen readers hear each account value once, as one '
      '"label, value" node', (t) async {
    final semantics = t.ensureSemantics();
    await _boot(t, _server());
    for (final (label, value) in [
      ('Email', 'ana.lopez@example.com'),
      ('Username', 'anafit'),
    ]) {
      expect(
        find.semantics.byPredicate((n) => n.label.contains(value)),
        findsOne,
        reason: '$value is announced once',
      );
      expect(
        find.semantics.byPredicate((n) => n.label == '$label\n$value'),
        findsOne,
      );
    }
    // The name is the screen's heading.
    expect(
      find.semantics.byPredicate(
        (n) =>
            n.getSemanticsData().flagsCollection.isHeader &&
            n.label == 'Ana López',
      ),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('the decorative glow adds no semantics node', (t) async {
    final semantics = t.ensureSemantics();
    Future<int> nodes(Widget child) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      return find.semantics.byPredicate((_) => true).evaluate().length;
    }

    final plain = await nodes(const Text('x'));
    final glowing = await nodes(
      const TopGlow(color: Colors.orange, child: Text('x')),
    );
    expect(glowing, plain);
    semantics.dispose();
  });

  testWidgets('account rows have tinted icons and a divider; no username '
      'row without a username', (t) async {
    await _boot(t, _server());
    final card = find.byKey(const Key('profile_account'));
    expect(
      find.descendant(of: card, matching: find.byType(IconBadge)),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: card, matching: find.byType(Divider)),
      findsOneWidget,
    );

    await t.pumpWidget(const SizedBox());
    await _boot(t, _server(username: ''));
    expect(find.text('Username'), findsNothing);
    expect(
      t.widget<Text>(find.byKey(const Key('profile_handle'))).data,
      'ana.lopez@example.com',
    );
    expect(
      find.descendant(of: card, matching: find.byType(Divider)),
      findsNothing,
    );
  });

  testWidgets('language rows: trailing radio, selected row raised, device '
      'language under System, switch is immediate', (t) async {
    await _boot(t, _server(), device: const [Locale('es', 'GT')]);
    final scheme = Theme.of(t.element(find.byType(ListView).last)).colorScheme;

    Finder row(AppLanguage l) => find.byKey(Key('language_${l.name}'));
    await _show(t, row(AppLanguage.en));
    for (final l in AppLanguage.values) {
      final radio = find.descendant(
        of: row(l),
        matching: find.byType(Radio<AppLanguage>),
      );
      expect(
        t.getCenter(radio).dx,
        greaterThan(t.getRect(row(l)).center.dx),
        reason: 'radio is trailing',
      );
      final tile = t.widget<RadioListTile<AppLanguage>>(row(l));
      expect(tile.selected, l == AppLanguage.en);
      expect(tile.selectedTileColor, scheme.surfaceContainerHigh);
    }
    expect(find.text('Device language (Español)'), findsOneWidget);

    await t.tap(row(AppLanguage.es));
    await t.pumpAndSettle();
    expect(find.text('Perfil'), findsWidgets);
    expect(
      t.widget<RadioListTile<AppLanguage>>(row(AppLanguage.es)).selected,
      isTrue,
    );
  });

  testWidgets('version is major.minor.patch+build, right-aligned in the '
      'licenses card', (t) async {
    await _boot(t, _server());
    final value = find.byKey(const Key('app_version_value'));
    await _show(t, value);
    expect(t.widget<Text>(value).data, '1.4.2+37');
    final tile = t.getRect(find.byKey(const Key('app_version')));
    expect(t.getRect(value).right, greaterThan(tile.right - 32));
    expect(t.getRect(value).left, greaterThan(tile.center.dx));
    // Same card as the licenses row.
    final card = find.ancestor(
      of: find.byKey(const Key('open_licenses')),
      matching: find.byType(AppCard),
    );
    expect(
      find.descendant(of: card, matching: find.byKey(const Key('app_version'))),
      findsOneWidget,
    );
  });

  testWidgets('logout is a full-width outlined pill in the error colour '
      'and still asks for confirmation', (t) async {
    await _boot(t, _server());
    final scheme = Theme.of(t.element(find.byType(ListView).last)).colorScheme;
    final button = find.byKey(const Key('logout_button'));
    await _show(t, button);
    final card = t.getRect(find.byKey(const Key('profile_account')));
    expect(t.getRect(button).width, closeTo(card.width, 0.5));
    final style = t.widget<OutlinedButton>(button).style!;
    expect(style.shape?.resolve({}), isA<StadiumBorder>());
    expect(style.side?.resolve({})?.color, scheme.error);
    expect(style.foregroundColor?.resolve({}), scheme.error);

    await tapLogout(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('logout_confirm')), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final language in [AppLanguage.es, AppLanguage.en]) {
      testWidgets('320x640 at 3x text: long name wraps and logout ends above '
          'the tab bar (${language.name}, ${brightness.name})', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = 3;
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await _boot(t, _server(name: _longName), language: language);
        expect(t.takeException(), isNull);
        final name = find.byKey(const Key('profile_name'));
        expect(t.getSize(name).width, lessThanOrEqualTo(320));
        expect(t.getSize(name).height, greaterThan(60), reason: 'wraps');

        // Drag rather than jumpTo(maxScrollExtent): at 3x text the lazy list
        // only estimates unbuilt children, and jumping to that estimate never
        // converges. Dragging lays children out in order, so the end is real.
        final list = _inProfile(find.byType(Scrollable)).first;
        final position = t.state<ScrollableState>(list).position;
        for (var i = 0; i < 50 && position.extentAfter > 0; i++) {
          await t.drag(list, const Offset(0, -400));
          await t.pumpAndSettle();
        }
        expect(position.extentAfter, 0, reason: 'reached the end of the list');
        final button = t.getRect(find.byKey(const Key('logout_button')));
        final nav = t.getRect(find.byType(NavigationBar));
        expect(button.bottom, lessThanOrEqualTo(nav.top));
        expect(t.takeException(), isNull);
      });
    }
  }
}
