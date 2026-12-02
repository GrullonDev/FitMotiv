import 'package:fit_motiv/core/app/app_routes.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Validates the stored session with the API before routing:
/// valid → home, rejected/no tokens → login, API unreachable → retry prompt
/// (tokens are kept so a flaky network does not log the user out).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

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

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Icon(
                    Icons.fitness_center_rounded,
                    size: 56,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.appTitle,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(l10n.appTagline, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 32),
                if (_checking)
                  const LoadingView()
                else if (_error != null) ...[
                  if (!notConfigured) ...[
                    Text(
                      l10n.sessionCheckFailed,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                  ],
                  InlineError(message: errorText(l10n, _error)),
                  if (!notConfigured) ...[
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _check, child: Text(l10n.retry)),
                    TextButton(
                      onPressed: _signInAgain,
                      child: Text(l10n.signInAgain),
                    ),
                  ],
                ],
                if (config.isDevelopment) ...[
                  const SizedBox(height: 24),
                  Chip(
                    avatar: const Icon(Icons.build_rounded, size: 16),
                    label: Text(l10n.devEnvironment),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
