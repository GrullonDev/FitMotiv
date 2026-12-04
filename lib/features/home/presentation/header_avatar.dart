import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The signed-in user's initials for screen headers. With [onTap] (usually
/// "open the Profile tab") it is an "Open profile" button.
class HeaderAvatar extends StatelessWidget {
  const HeaderAvatar({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    return InitialsAvatar(
      key: const Key('header_avatar'),
      initials: profile?.initials ?? '?',
      onTap: onTap,
      semanticLabel: AppLocalizations.of(context)!.openProfile,
    );
  }
}
