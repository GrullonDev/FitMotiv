import 'package:fit_motiv/core/l10n/error_text.dart';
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
    final water = context.watch<HydrationProvider>();
    final glasses = water.glasses;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(l10n.waterTracker, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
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
                    onPressed: water.isSaving || glasses == 0
                        ? null
                        : water.removeGlass,
                    icon: const Icon(Icons.remove),
                  ),
                  Expanded(
                    child: Text(
                      l10n.waterCount(glasses, water.dailyTarget),
                      key: const Key('water_count'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton.filled(
                    key: const Key('water_add'),
                    tooltip: l10n.addGlass,
                    onPressed: water.isSaving ? null : water.addGlass,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (glasses / water.dailyTarget).clamp(0, 1).toDouble(),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              if (water.goalReached) ...[
                const SizedBox(height: 8),
                Text(l10n.waterReached),
              ],
              if (water.error != null) ...[
                const SizedBox(height: 8),
                InlineError(message: errorText(l10n, water.error)),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
