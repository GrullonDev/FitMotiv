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
  const AppVersionTile({
    super.key,
    this.read = readInstalledVersion,
    this.leading = const Icon(Icons.info_outline),
    this.divider,
  });

  final Future<String> Function() read;
  final Widget leading;

  /// Drawn above the tile only when a version is shown.
  final Widget? divider;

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
        final tile = ListTile(
          key: const Key('app_version'),
          leading: widget.leading,
          title: Text(l10n.appVersion),
          // Right-aligned; wraps under the label only when it cannot fit.
          trailing: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.4,
            ),
            child: Text(
              version,
              key: const Key('app_version_value'),
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
        final divider = widget.divider;
        if (divider == null) return tile;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [divider, tile],
        );
      },
    );
  }
}
