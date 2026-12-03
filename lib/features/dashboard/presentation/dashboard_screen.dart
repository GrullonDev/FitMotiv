import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/home/presentation/header_avatar.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_card.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_provider.dart';
import 'package:fit_motiv/features/progress/domain/weekly_activity.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/routine_detail_screen.dart';
import 'package:fit_motiv/features/routines/presentation/workout_labels.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Home / Today: greeting, the quote of the day, the next workout, hydration
/// and a progress snapshot.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onOpenRoutines,
    this.onOpenProgress,
    this.onOpenProfile,
  });

  final VoidCallback? onOpenRoutines;
  final VoidCallback? onOpenProgress;
  final VoidCallback? onOpenProfile;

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
    final profile = context.watch<AuthProvider>().profile;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateFormat.MMMMEEEEd(locale).format(DateTime.now());

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          children: [
            ScreenHeader(
              subtitle: _capitalize(today),
              title: l10n.greeting(profile?.firstName ?? ''),
              trailing: HeaderAvatar(onTap: widget.onOpenProfile),
            ),
            const SizedBox(height: AppSpacing.md),
            const _QuoteCard(),
            const SizedBox(height: AppSpacing.md),
            _NextWorkoutCard(onOpenRoutines: widget.onOpenRoutines),
            const SizedBox(height: AppSpacing.md),
            const HydrationCard(),
            const SizedBox(height: AppSpacing.lg - AppSpacing.xs),
            SectionHeader(
              title: l10n.yourProgress,
              action: widget.onOpenProgress == null
                  ? null
                  : TextButton(
                      onPressed: widget.onOpenProgress,
                      child: Text(l10n.seeAll),
                    ),
            ),
            const _ProgressSnapshot(),
          ],
        ),
      ),
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Hero card for the workout of the day (Stitch "Today's Session").
class _NextWorkoutCard extends StatelessWidget {
  const _NextWorkoutCard({this.onOpenRoutines});

  final VoidCallback? onOpenRoutines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dashboard = context.watch<DashboardProvider>();
    final workout = dashboard.workoutOfTheDay;

    if (workout != null && dashboard.workoutError == null) {
      return _WorkoutHero(workout: workout);
    }

    final Widget body;
    if (dashboard.isLoading && workout == null) {
      body = const LinearProgressIndicator();
    } else if (dashboard.workoutError != null) {
      body = InlineError(
        message: errorText(l10n, dashboard.workoutError),
        onRetry: dashboard.load,
      );
    } else {
      body = Text(l10n.noWorkoutOfDay, style: theme.textTheme.bodyLarge);
    }
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.workoutOfTheDay, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          body,
          if (onOpenRoutines != null && dashboard.workoutError == null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onOpenRoutines,
                icon: const Icon(Icons.arrow_forward),
                label: Text(l10n.routines),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WorkoutHero extends StatelessWidget {
  const _WorkoutHero({required this.workout});

  final Workout workout;

  void _open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          RoutineDetailScreen(workoutId: workout.id, title: workout.name),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onHero = scheme.onPrimary;
    // Navy chips and CTA on the coral card (white in the light theme).
    final chipBg = scheme.surfaceContainerLowest;
    final chipFg = scheme.onSurface;

    return AppCard(
      color: scheme.primary,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department, color: onHero, size: 18),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  l10n.workoutOfTheDay,
                  style: theme.textTheme.labelMedium?.copyWith(color: onHero),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            workout.name,
            style: theme.textTheme.headlineSmall?.copyWith(color: onHero),
          ),
          if (workout.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              workout.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(color: onHero),
            ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              if (workout.durationMinutes > 0)
                InfoPill(
                  icon: Icons.schedule,
                  label: l10n.minutesShort(workout.durationMinutes),
                  background: chipBg,
                  foreground: chipFg,
                ),
              if (workout.difficulty.isNotEmpty)
                InfoPill(
                  icon: Icons.signal_cellular_alt,
                  label: difficultyLabel(l10n, workout.difficulty),
                  background: chipBg,
                  foreground: chipFg,
                ),
              if (workout.category.isNotEmpty)
                InfoPill(
                  icon: categoryIcon(workout.category),
                  label: categoryLabel(l10n, workout.category),
                  background: chipBg,
                  foreground: chipFg,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md - AppSpacing.xs),
          FilledButton.icon(
            key: const Key('home_open_workout'),
            style: FilledButton.styleFrom(
              backgroundColor: chipBg,
              foregroundColor: scheme.primary,
              minimumSize: const Size.fromHeight(kMinTouchTarget),
              shape: const StadiumBorder(),
            ),
            onPressed: () => _open(context),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.viewWorkout),
          ),
        ],
      ),
    );
  }
}

class _ProgressSnapshot extends StatelessWidget {
  const _ProgressSnapshot();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final progress = context.watch<ProgressProvider>();

    if (progress.isLoading && !progress.hasLoaded) {
      return const AppCard(child: LinearProgressIndicator());
    }
    if (progress.error != null && !progress.hasLoaded) {
      return InlineError(
        message: errorText(l10n, progress.error),
        onRetry: progress.load,
      );
    }
    final weight = progress.latestWeight;
    final week = WeeklyActivity.from(
      progress.sessions,
      now: DateTime.now(),
      firstDayOfWeekIndex: MaterialLocalizations.of(
        context,
      ).firstDayOfWeekIndex,
    );
    final tiles = [
      StatTile(
        icon: Icons.monitor_weight_outlined,
        label: l10n.latestWeight,
        value: weight == null
            ? '—'
            : l10n.weightWithUnit(weight.toStringAsFixed(1)),
      ),
      StatTile(
        icon: Icons.fitness_center,
        tone: StatTone.secondary,
        label: l10n.workoutsThisWeek,
        value: '${week.sessions}',
      ),
      StatTile(
        icon: Icons.flag_outlined,
        tone: StatTone.tertiary,
        label: l10n.activeGoals,
        value: '${progress.activeGoals}',
      ),
    ];
    return StatGrid(children: tiles);
  }
}

/// Compact card with today's quote, in the current app language.
class _QuoteCard extends StatelessWidget {
  const _QuoteCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quote = context.watch<DashboardProvider>().quote;
    if (quote == null) return const SizedBox.shrink();
    final text = quote.textFor(Localizations.localeOf(context).languageCode);
    final accent = scheme.tertiary;
    return AppCard(
      key: const Key('daily_quote'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - AppSpacing.xs,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.format_quote_rounded, color: accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quoteOfTheDay,
                  style: theme.textTheme.labelSmall?.copyWith(color: accent),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  key: ValueKey('daily_quote_${quote.id}'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
