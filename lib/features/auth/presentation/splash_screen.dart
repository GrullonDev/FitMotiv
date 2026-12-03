import 'package:fit_motiv/core/app/app_routes.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/profile/presentation/app_version_tile.dart'
    show readInstalledVersion;
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Validates the stored session with the API before routing:
/// valid → home, rejected/no tokens → login, API unreachable → retry prompt
/// (tokens are kept so a flaky network does not log the user out).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.readVersion = readInstalledVersion});

  /// Installed `major.minor.patch+build` for the version pill.
  final Future<String> Function() readVersion;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Object? _error;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final config = context.read<AppConfig>();
    if (!config.isConfigured) {
      setState(() {
        _checking = false;
        _error = const ApiException(ApiErrorKind.notConfigured);
      });
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final result = await context.read<AuthProvider>().checkSession();
    if (!mounted) return;
    switch (result.status) {
      case SessionStatus.authenticated:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      case SessionStatus.unauthenticated:
        final messenger = ScaffoldMessenger.of(context);
        final l10n = AppLocalizations.of(context)!;
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
        // Stored tokens existed but were rejected: tell the user once why
        // they are back on the login screen.
        if (result.error != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.errorUnauthorized)),
          );
        }
      case SessionStatus.unreachable:
        setState(() {
          _checking = false;
          _error = result.error;
        });
    }
  }

  Future<void> _signInAgain() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final config = context.watch<AppConfig>();
    final notConfigured =
        _error is ApiException &&
        (_error! as ApiException).kind == ApiErrorKind.notConfigured;

    final scheme = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth - 2 * AppSpacing.lg,
                minHeight: constraints.maxHeight - 2 * AppSpacing.md,
              ),
              // Version pill at the top, brand and status in the middle,
              // DEV badge at the bottom; scrolls when text is very large.
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _VersionPill(read: widget.readVersion),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        const _BrandTile(),
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: AppTypography.display,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.appTagline,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        if (_checking)
                          const _CheckingSession()
                        else if (_error != null) ...[
                          if (!notConfigured) ...[
                            Text(
                              l10n.sessionCheckFailed,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          InlineError(message: errorText(l10n, _error)),
                          if (!notConfigured) ...[
                            const SizedBox(height: AppSpacing.md),
                            FilledButton(
                              onPressed: _check,
                              child: Text(l10n.retry),
                            ),
                            TextButton(
                              onPressed: _signInAgain,
                              child: Text(l10n.signInAgain),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  if (config.isDevelopment)
                    _DevBadge(label: l10n.devEnvironment)
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small outlined pill with the installed version; hidden until (and
/// unless) the platform reports it.
class _VersionPill extends StatefulWidget {
  const _VersionPill({required this.read});

  final Future<String> Function() read;

  @override
  State<_VersionPill> createState() => _VersionPillState();
}

class _VersionPillState extends State<_VersionPill> {
  // A failed read leaves snapshot.data null, so the pill stays hidden.
  late final Future<String> _version = widget.read();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return FutureBuilder<String>(
      future: _version,
      builder: (context, snapshot) {
        final version = snapshot.data ?? '';
        if (version.isEmpty) {
          // Keeps the layout stable while the version loads.
          return const SizedBox(height: 28);
        }
        return Semantics(
          label: l10n.appVersionValue(version),
          excludeSemantics: true,
          child: Container(
            key: const Key('splash_version'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md - AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Text(
              l10n.versionPill(version),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Coral rounded tile with the dumbbell icon and a soft warm glow.
class _BrandTile extends StatelessWidget {
  const _BrandTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 176,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft warm glow: a radial gradient that fades to transparent.
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    scheme.primary.withValues(alpha: dark ? 0.34 : 0.22),
                    scheme.primary.withValues(alpha: 0),
                  ],
                ),
              ),
              child: const SizedBox.expand(),
            ),
            Container(
              key: const Key('splash_logo'),
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(AppRadii.xl),
              ),
              child: Icon(
                Icons.fitness_center_rounded,
                size: 48,
                color: scheme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin indeterminate bar and a short status. With reduced motion (the
/// platform's "remove animations" setting) the bar is static.
class _CheckingSession extends StatelessWidget {
  const _CheckingSession();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      label: l10n.checkingSession,
      excludeSemantics: true,
      child: Column(
        key: const Key('splash_checking'),
        children: [
          SizedBox(
            width: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: LinearProgressIndicator(
                minHeight: 4,
                // null = indeterminate (animated).
                value: reduceMotion ? 0.35 : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md - AppSpacing.xs),
          Text(
            l10n.checkingSession,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// "DEV environment" badge near the bottom of dev builds.
class _DevBadge extends StatelessWidget {
  const _DevBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const Key('splash_dev_badge'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: scheme.tertiaryContainer,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.build_rounded,
            size: 14,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onTertiaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
