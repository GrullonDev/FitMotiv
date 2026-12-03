import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// `major.minor.patch+build`, e.g. `1.0.0+1`. Both values come from
/// `pubspec.yaml` through the native package (Android `versionName` /
/// `versionCode`, iOS `CFBundleShortVersionString` / `CFBundleVersion`).
String formatAppVersion(String version, String buildNumber) =>
    buildNumber.isEmpty ? version : '$version+$buildNumber';

/// Reads the installed version and build number at runtime.
Future<String> readInstalledVersion() async {
  final info = await PackageInfo.fromPlatform();
  return formatAppVersion(info.version, info.buildNumber);
}

/// Profile row with the installed app version. Hidden if the platform
/// cannot report it.
class AppVersionTile extends StatefulWidget {
  const AppVersionTile({super.key, this.read = readInstalledVersion});

  final Future<String> Function() read;

  @override
  State<AppVersionTile> createState() => _AppVersionTileState();
}

class _AppVersionTileState extends State<AppVersionTile> {
  late final Future<String> _version = widget.read();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<String>(
      future: _version,
      builder: (context, snapshot) {
        final version = snapshot.data;
        if (version == null || version.isEmpty) return const SizedBox.shrink();
        return ListTile(
          key: const Key('app_version'),
          leading: const Icon(Icons.info_outline),
          title: Text(l10n.appVersion),
          subtitle: Text(version),
        );
      },
    );
  }
}
