import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_card.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_provider.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/presentation/routine_detail_screen.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onOpenRoutines});

  final VoidCallback? onOpenRoutines;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DashboardProvider>().ensureLoaded();
      context.read<HydrationProvider>().ensureLoaded();
      context.read<ProgressProvider>().ensureLoaded();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<DashboardProvider>().load(),
      context.read<HydrationProvider>().load(),
      context.read<ProgressProvider>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final profile = context.watch<AuthProvider>().profile;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              l10n.greeting(profile?.firstName ?? ''),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const HydrationCard(),
            const SizedBox(height: 16),
            const _ProgressSummaryCard(),
            const SizedBox(height: 16),
            _WorkoutOfTheDayCard(onOpenRoutines: widget.onOpenRoutines),
            const SizedBox(height: 16),
            const _QuoteCard(),
          ],
        ),
      ),
    );
  }
}

class _ProgressSummaryCard extends StatelessWidget {
  const _ProgressSummaryCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final progress = context.watch<ProgressProvider>();

    Widget body;
    if (progress.isLoading && !progress.hasLoaded) {
      body = const LinearProgressIndicator();
    } else if (progress.error != null && !progress.hasLoaded) {
      body = InlineError(
        message: errorText(l10n, progress.error),
        onRetry: progress.load,
      );
    } else {
      final weight = progress.latestWeight;
      body = Row(
        children: [
          _Stat(
            icon: Icons.monitor_weight_outlined,
            label: l10n.latestWeight,
            value: weight == null
                ? '—'
                : l10n.weightWithUnit(weight.toStringAsFixed(1)),
          ),
          _Stat(
            icon: Icons.fitness_center,
            label: l10n.workoutsCompleted,
            value: '${progress.totalSessions}',
          ),
          _Stat(
            icon: Icons.flag_outlined,
            label: l10n.activeGoals,
            value: '${progress.activeGoals}',
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.yourProgress, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            body,
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _WorkoutOfTheDayCard extends StatelessWidget {
  const _WorkoutOfTheDayCard({this.onOpenRoutines});

  final VoidCallback? onOpenRoutines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dashboard = context.watch<DashboardProvider>();
    final workout = dashboard.workoutOfTheDay;

    Widget body;
    if (dashboard.isLoading && workout == null) {
      body = const LinearProgressIndicator();
    } else if (dashboard.workoutError != null) {
      body = InlineError(
        message: errorText(l10n, dashboard.workoutError),
        onRetry: dashboard.load,
      );
    } else if (workout == null) {
      body = Text(l10n.noWorkoutOfDay);
    } else {
      body = ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.directions_run, size: 32),
        title: Text(workout.name),
        subtitle: Text(
          [
            if (workout.durationMinutes > 0)
              l10n.minutesShort(workout.durationMinutes),
            if (workout.category.isNotEmpty) workout.category,
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                RoutineDetailScreen(workoutId: workout.id, title: workout.name),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.workoutOfTheDay,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (onOpenRoutines != null)
                  TextButton(
                    onPressed: onOpenRoutines,
                    child: Text(l10n.routines),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            body,
          ],
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final quote = context.watch<DashboardProvider>().quote;
    if (quote == null) return const SizedBox.shrink();
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(l10n.quoteOfTheDay, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Icon(Icons.format_quote, color: theme.colorScheme.primary),
            Text(
              '"${quote.text}"',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
            if (quote.author.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('— ${quote.author}', style: theme.textTheme.bodySmall),
            ],
            if (quote.isFallback) ...[
              const SizedBox(height: 6),
              Text(
                l10n.quoteOfflineFallback,
                key: const Key('quote_fallback'),
                style: theme.textTheme.labelSmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
