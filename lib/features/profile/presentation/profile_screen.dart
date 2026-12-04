import 'package:fit_motiv/core/app/app_routes.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/profile/presentation/app_version_tile.dart';
import 'package:fit_motiv/features/profile/presentation/language_section.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Profile: identity from `GET /users/me`, app language, licenses, the
/// installed app version and logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('logout_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final username = profile?.username.trim() ?? '';
    final email = profile?.email ?? '';
    // Shown under the name for sighted users; the account card below
    // announces both values, so the line is excluded from semantics.
    final handle = [
      if (username.isNotEmpty) '@$username',
      if (email.isNotEmpty) email,
    ].join(' · ');

    return TopGlow(
      color: scheme.tertiary,
      height: 240,
      child: SafeArea(
        bottom: false,
        child: ListView(
          key: const Key('profile_list'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          children: [
            Center(
              child: DecoratedBox(
                key: const Key('profile_avatar'),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.35),
                      blurRadius: 24,
                    ),
                  ],
                ),
                child: InitialsAvatar(
                  initials: profile?.initials ?? '?',
                  size: 76,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md - AppSpacing.xs),
            Semantics(
              header: true,
              child: Text(
                profile?.displayName ?? '',
                key: const Key('profile_name'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: AppTypography.heading,
                ),
              ),
            ),
            if (handle.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              ExcludeSemantics(
                child: Text(
                  handle,
                  key: const Key('profile_handle'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              key: const Key('profile_account'),
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.email_outlined,
                    label: l10n.email,
                    value: email,
                  ),
                  if (username.isNotEmpty) ...[
                    const Divider(height: 1, indent: 64),
                    _InfoRow(
                      icon: Icons.alternate_email,
                      label: l10n.username,
                      value: username,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md - AppSpacing.xs),
            const AppCard(padding: EdgeInsets.zero, child: LanguageSection()),
            const SizedBox(height: AppSpacing.md - AppSpacing.xs),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('open_licenses'),
                    leading: _TintedIcon(Icons.description_outlined),
                    title: Text(l10n.openSourceLicenses),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: l10n.appTitle,
                    ),
                  ),
                  const AppVersionTile(
                    leading: _TintedIcon(Icons.info_outline),
                    divider: Divider(height: 1, indent: 64),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              key: const Key('logout_button'),
              onPressed: auth.isBusy ? null : () => _logout(context),
              icon: const Icon(Icons.logout),
              label: Text(l10n.logout),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error),
                shape: AppRadii.pill,
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small icon on a tinted circle, used as a list row's leading widget.
class _TintedIcon extends StatelessWidget {
  const _TintedIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconBadge(
      icon: icon,
      size: 36,
      background: scheme.primary.withValues(alpha: 0.14),
      foreground: scheme.primary,
    );
  }
}

/// Label above value, read as one "Email, value" node.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ListTile(
        leading: _TintedIcon(icon),
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}
