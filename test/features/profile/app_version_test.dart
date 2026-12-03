// Profile > App version: runtime package version shown as version+build,
// localized label, and pubspec.yaml as the only source of both values.
import 'dart:io';

import 'package:fit_motiv/features/profile/presentation/app_version_tile.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/full_stack_test.dart' show FakeServer;
import '../../app/stitch_screens_test.dart' show boot, openTab;

void mockPackage({String version = '1.0.0', String buildNumber = '1'}) {
  PackageInfo.setMockInitialValues(
    appName: 'FitMotiv',
    packageName: 'com.grullondev.fitMotiv',
    version: version,
    buildNumber: buildNumber,
    buildSignature: '',
  );
}

Widget host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  test('formats major.minor.patch+build', () {
    expect(formatAppVersion('1.0.0', '1'), '1.0.0+1');
    expect(formatAppVersion('2.3.14', '205'), '2.3.14+205');
    expect(formatAppVersion('1.0.0', ''), '1.0.0');
  });

  test('reads the native package version at runtime', () async {
    mockPackage(version: '1.2.3', buildNumber: '45');
    expect(await readInstalledVersion(), '1.2.3+45');
  });

  testWidgets('hidden when the platform cannot report a version', (t) async {
    await t.pumpWidget(
      host(AppVersionTile(read: () => Future.error(StateError('no plugin')))),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('app_version')), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final (locale, profile, label) in [
    (const Locale('en'), 'Profile', 'App version'),
    (const Locale('es', 'GT'), 'Perfil', 'Versión de la app'),
  ]) {
    testWidgets('Profile shows the installed version '
        '(${locale.languageCode})', (t) async {
      mockPackage();
      await boot(t, FakeServer(), locale: locale);
      await openTab(t, profile);
      await t.scrollUntilVisible(
        find.byKey(const Key('app_version')),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      final tile = find.byKey(const Key('app_version'));
      expect(
        find.descendant(of: tile, matching: find.text(label)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('1.0.0+1')),
        findsOneWidget,
      );
    });
  }

  group('pubspec.yaml is the single source of the version', () {
    test('pubspec declares major.minor.patch+build', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(
        RegExp(
          r'^version: \d+\.\d+\.\d+\+\d+$',
          multiLine: true,
        ).hasMatch(pubspec),
        isTrue,
      );
    });

    test('Android takes versionName/versionCode from Flutter, no suffix', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      final active = gradle
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('//'))
          .join('\n');
      expect(active, contains('versionCode = flutter.versionCode'));
      expect(active, contains('versionName = flutter.versionName'));
      expect(active, isNot(contains('versionNameSuffix')));
      expect(active, isNot(contains('versionCodeOverride')));
      expect(active, isNot(contains('versionNameOverride')));
    });

    test('iOS Runner reads FLUTTER_BUILD_NAME/NUMBER', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains(r'$(FLUTTER_BUILD_NAME)'));
      expect(plist, contains(r'$(FLUTTER_BUILD_NUMBER)'));
      // Every Runner configuration (INFOPLIST_FILE = Runner/Info.plist) uses
      // the Flutter build number and sets no MARKETING_VERSION of its own.
      final pbx = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      final runner = RegExp(r'buildSettings = \{([^}]*)\};')
          .allMatches(pbx)
          .map((m) => m[1]!)
          .where((s) => s.contains('INFOPLIST_FILE = Runner/Info.plist;'))
          .toList();
      expect(runner, hasLength(9));
      for (final settings in runner) {
        expect(
          settings,
          contains(r'CURRENT_PROJECT_VERSION = "$(FLUTTER_BUILD_NUMBER)";'),
        );
        expect(settings, isNot(contains('MARKETING_VERSION')));
      }
    });
  });
}
