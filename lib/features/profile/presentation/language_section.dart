import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Language names are shown in their own language so they stay
/// recognizable whatever the current UI language is.
String languageName(Locale locale) =>
    locale.languageCode == 'es' ? 'Español' : 'English';

String appLanguageLabel(AppLocalizations l10n, AppLanguage language) =>
    switch (language) {
      AppLanguage.system => l10n.languageSystem,
      AppLanguage.es => 'Español',
      AppLanguage.en => 'English',
    };

/// Profile > Language: System (default), Español or English, as native
/// radio buttons. A choice applies immediately and is saved.
class LanguageSection extends StatelessWidget {
  const LanguageSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = context.watch<LocaleController>();
    return Column(
      key: const Key('language_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              IconBadge(
                icon: Icons.translate,
                size: 36,
                background: theme.colorScheme.primary.withValues(alpha: 0.14),
                foreground: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.language,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
            ],
          ),
        ),
        RadioGroup<AppLanguage>(
          groupValue: controller.language,
          onChanged: (value) {
            if (value != null) controller.setLanguage(value);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              children: [
                for (final language in AppLanguage.values)
                  RadioListTile<AppLanguage>(
                    key: Key('language_${language.name}'),
                    value: language,
                    controlAffinity: ListTileControlAffinity.trailing,
                    // The selected row sits slightly raised.
                    selected: language == controller.language,
                    selectedTileColor: theme.colorScheme.surfaceContainerHigh,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadii.md),
                      ),
                    ),
                    title: Text(appLanguageLabel(l10n, language)),
                    subtitle: language == AppLanguage.system
                        ? Text(
                            l10n.languageSystemResolved(
                              languageName(controller.systemLocale),
                            ),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
