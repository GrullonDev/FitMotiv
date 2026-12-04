import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_labels.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Catalog card: coral category icon, name, category and equipment,
/// description, level (green or amber) and duration. The whole card opens
/// the detail; "View workout" marks the action.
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
    // Beginner reads green; intermediate and advanced read amber; an
    // unknown level stays neutral.
    final levelColor = switch (level) {
      1 => scheme.secondary,
      2 || 3 => scheme.tertiary,
      _ => scheme.onSurfaceVariant,
    };
    final meta = [
      if (workout.category.isNotEmpty) categoryLabel(l10n, workout.category),
      equipment.isEmpty ? l10n.noEquipment : equipment.join(', '),
    ].join(' · ');
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon: categoryIcon(workout.category),
                background: scheme.primary,
                foreground: scheme.onPrimary,
                size: 40,
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(workout.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(meta, style: muted),
                  ],
                ),
              ),
            ],
          ),
          if (workout.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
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
          // Both sides shrink-wrap (up to half each), so the action stays at
          // the lower right even when either side wraps at large text.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Wrap(
                  spacing: AppSpacing.sm + 4,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (workout.difficulty.isNotEmpty)
                      _Meta(
                        icon: Icons.signal_cellular_alt,
                        label: difficultyLabel(l10n, workout.difficulty),
                        color: levelColor,
                      ),
                    if (workout.durationMinutes > 0)
                      _Meta(
                        icon: Icons.schedule,
                        label: l10n.minutesShort(workout.durationMinutes),
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Row(
                  key: const Key('routine_view'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.viewWorkout,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    ExcludeSemantics(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
