import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_labels.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Catalog card: category icon, name, description and real metadata
/// (duration, level, category, equipment). The whole card opens the detail.
class RoutineCard extends StatelessWidget {
  const RoutineCard({super.key, required this.workout, required this.onTap});

  final Workout workout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final level = difficultyLevel(workout.difficulty);
    final language = Localizations.localeOf(context).languageCode;
    final equipment = [
      for (final item in realEquipment(workout.equipment))
        BuiltinCatalog.equipmentName(item, language),
    ];
    final (levelBg, levelFg) = switch (level) {
      1 => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      2 => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      3 => (scheme.primaryContainer, scheme.onPrimaryContainer),
      _ => (scheme.surfaceContainerLow, scheme.onSurfaceVariant),
    };

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: categoryIcon(workout.category),
            background: scheme.primaryContainer,
            foreground: scheme.onPrimaryContainer,
            size: 48,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(workout.name, style: theme.textTheme.titleLarge),
                if (workout.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    workout.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    if (workout.durationMinutes > 0)
                      InfoPill(
                        icon: Icons.schedule,
                        label: l10n.minutesShort(workout.durationMinutes),
                      ),
                    if (workout.difficulty.isNotEmpty)
                      InfoPill(
                        icon: Icons.signal_cellular_alt,
                        label: difficultyLabel(l10n, workout.difficulty),
                        background: levelBg,
                        foreground: levelFg,
                      ),
                    if (workout.category.isNotEmpty)
                      InfoPill(label: categoryLabel(l10n, workout.category)),
                    InfoPill(
                      icon: Icons.fitness_center,
                      label: equipment.isEmpty
                          ? l10n.noEquipment
                          : equipment.join(', '),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          ExcludeSemantics(
            child: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
