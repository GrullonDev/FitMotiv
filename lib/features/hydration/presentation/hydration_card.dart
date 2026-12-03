import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HydrationCard extends StatelessWidget {
  const HydrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final water = context.watch<HydrationProvider>();
    final glasses = water.glasses;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: Icons.water_drop,
                background: scheme.surfaceContainerHigh,
                foreground: scheme.onSurface,
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Text(
                  l10n.waterTracker,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (water.isLoading && glasses == null)
            const LinearProgressIndicator()
          else if (glasses == null)
            InlineError(
              message: errorText(l10n, water.error),
              onRetry: water.load,
            )
          else ...[
            Row(
              children: [
                IconButton.outlined(
                  key: const Key('water_remove'),
                  tooltip: l10n.removeGlass,
                  constraints: const BoxConstraints.tightFor(
                    width: kMinTouchTarget,
                    height: kMinTouchTarget,
                  ),
                  onPressed: water.isSaving || glasses == 0
                      ? null
                      : water.removeGlass,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.waterCount(glasses, water.dailyTarget),
                      key: const Key('water_count'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.tabular,
                    ),
                  ),
                ),
                IconButton.filled(
                  key: const Key('water_add'),
                  tooltip: l10n.addGlass,
                  constraints: const BoxConstraints.tightFor(
                    width: kMinTouchTarget,
                    height: kMinTouchTarget,
                  ),
                  onPressed: water.isSaving ? null : water.addGlass,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            ExcludeSemantics(
              child: _GlassMeter(filled: glasses, target: water.dailyTarget),
            ),
            if (water.goalReached) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.waterReached,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (water.error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              InlineError(message: errorText(l10n, water.error)),
            ],
          ],
        ],
      ),
    );
  }
}

/// One segment per glass of the daily target (visual only; the count text
/// above carries the value for screen readers).
class _GlassMeter extends StatelessWidget {
  const _GlassMeter({required this.filled, required this.target});

  final int filled;
  final int target;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < target; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: AnimatedContainer(
              duration: AppMotion.stateChange,
              curve: AppMotion.curve,
              height: 10,
              decoration: BoxDecoration(
                color: i < filled
                    ? scheme.secondary
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
