// Splash: version pill, session status, DEV badge, reduced motion and
// large text, while the stored session is still being checked.
import 'package:dio/dio.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/features/auth/presentation/splash_screen.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../app/full_stack_test.dart' show FakeServer, Harness;
import '../../helpers/app_fonts.dart';
import '../../helpers/fake_http.dart' show ok;

/// Boots the app with a session check that is still in flight.
Future<void> bootChecking(
  WidgetTester t, {
  Locale locale = const Locale('en'),
  AppEnvironment environment = AppEnvironment.prod,
}) async {
  final s = FakeServer();
  s.overrides['/users/me'] = (o) => Future<ResponseBody>.delayed(
    const Duration(seconds: 5),
    () => ok({'id': 'u1', 'email': 'qa@example.com', 'full_name': 'Qa B'}),
  );
  await t.pumpWidget(
    Harness(
      s,
      access: s.access,
      refresh: s.refresh,
      locale: locale,
      environment: environment,
    ).build(),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
}

/// Lets the delayed session check finish so no timer is left pending.
Future<void> finish(WidgetTester t) async {
  await t.pump(const Duration(seconds: 6));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'FitMotiv',
      packageName: 'com.grullondev.fitMotiv',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    ),
  );

  testWidgets('shows the installed version, a status and the brand', (t) async {
    final semantics = t.ensureSemantics();
    await bootChecking(t);
    expect(find.text('v1.2.3+45'), findsOneWidget);
    expect(find.bySemanticsLabel('App version 1.2.3+45'), findsOneWidget);
    expect(find.text('FitMotiv'), findsOneWidget);
    expect(find.text('Checking your session'), findsOneWidget);
    expect(
      t.getSemantics(find.byKey(const Key('splash_checking'))),
      isSemantics(label: 'Checking your session', isLiveRegion: true),
    );
    expect(find.byKey(const Key('splash_dev_badge')), findsNothing);
    // The pill sits above the logo.
    expect(
      t.getBottomLeft(find.byKey(const Key('splash_version'))).dy,
      lessThan(t.getTopLeft(find.byKey(const Key('splash_logo'))).dy),
    );
    await finish(t);
    semantics.dispose();
  });

  testWidgets('Spanish status and DEV badge near the bottom in dev builds', (
    t,
  ) async {
    await bootChecking(
      t,
      locale: const Locale('es', 'GT'),
      environment: AppEnvironment.dev,
    );
    expect(find.text('Verificando tu sesión'), findsOneWidget);
    final badge = find.byKey(const Key('splash_dev_badge'));
    expect(badge, findsOneWidget);
    expect(
      t.getTopLeft(badge).dy,
      greaterThan(t.getBottomLeft(find.text('Verificando tu sesión')).dy),
    );
    await finish(t);
  });

  testWidgets('reduced motion: the loading bar is static', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await bootChecking(t);
    final bar = t.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, isNotNull);
    await finish(t);
  });

  testWidgets('animated loading bar by default', (t) async {
    await bootChecking(t);
    final bar = t.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, isNull);
    await finish(t);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits 320x640 at 3x text (${brightness.name}, dev, es)', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 3;
      t.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      await bootChecking(
        t,
        locale: const Locale('es', 'GT'),
        environment: AppEnvironment.dev,
      );
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(
        find.byKey(const Key('splash_dev_badge')),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(t.takeException(), isNull);
      await finish(t);
    });
  }

  testWidgets('a failed version read hides the pill', (t) async {
    await t.pumpWidget(
      Provider<AppConfig>.value(
        // Unconfigured: the session check stops without calling the API.
        value: const AppConfig(
          apiBaseUrl: '',
          environment: AppEnvironment.prod,
          httpLogging: false,
        ),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreen(
            readVersion: () => Future<String>.error(StateError('no info')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('splash_version')), findsNothing);
    expect(find.text('FitMotiv'), findsOneWidget);
  });
}
