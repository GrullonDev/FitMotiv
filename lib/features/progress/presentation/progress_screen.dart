import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/home/presentation/header_avatar.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/domain/weekly_activity.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProgressProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _runAndReport(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(l10n.savedSuccessfully)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l10n, e))));
    }
  }

  Future<void> _addWeight() async {
    final result = await showDialog<(double, String)>(
      context: context,
      builder: (_) => const _WeightDialog(),
    );
    if (result == null || !mounted) return;
    final provider = context.read<ProgressProvider>();
    await _runAndReport(() => provider.logWeight(result.$1, notes: result.$2));
  }

  Future<void> _addGoal() async {
    final result = await showDialog<_GoalInput>(
      context: context,
      builder: (_) => const _GoalDialog(),
    );
    if (result == null || !mounted) return;
    final provider = context.read<ProgressProvider>();
    await _runAndReport(
      () => provider.createGoal(
        title: result.title,
        description: result.description,
        targetValue: result.target,
        unit: result.unit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final progress = context.watch<ProgressProvider>();

    // With large text the extended FAB would be wider than the screen and
    // cover the tabs, so it collapses to an icon (label kept as tooltip).
    final compactFab = MediaQuery.textScalerOf(context).scale(10) > 13;
    Widget fabFor(Key key, VoidCallback onPressed, String label) {
      final enabled = progress.hasLoaded ? onPressed : null;
      return compactFab
          ? FloatingActionButton(
              key: key,
              onPressed: enabled,
              tooltip: label,
              child: const Icon(Icons.add),
            )
          : FloatingActionButton.extended(
              key: key,
              onPressed: enabled,
              icon: const Icon(Icons.add),
              label: Text(label),
            );
    }

    // An empty, loaded Weight tab offers its own inline button instead.
    final weightEmpty =
        progress.hasLoaded &&
        progress.error == null &&
        progress.weightLog.isEmpty;
    final fab = switch (_tabs.index) {
      0 when weightEmpty => null,
      0 => fabFor(const Key('add_weight'), _addWeight, l10n.registerWeight),
      1 => fabFor(const Key('add_goal'), _addGoal, l10n.newGoal),
      _ => null,
    };

    return Scaffold(
      floatingActionButton: fab,
      body: SafeArea(
        bottom: false,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              sliver: SliverList.list(
                children: [
                  ScreenHeader(
                    title: l10n.progress,
                    subtitle: l10n.progressSubtitle,
                    trailing: HeaderAvatar(onTap: widget.onOpenProfile),
                  ),
                  if (progress.hasLoaded && progress.error == null) ...[
                    const SizedBox(height: AppSpacing.md - AppSpacing.xs),
                    _Overview(progress: progress),
                  ],
                ],
              ),
            ),
            // The pinned TabBar overlaps the tab bodies once the header
            // collapses; each _TabPage injects this overlap so its first
            // item starts below the TabBar.
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarHeader(
                  color: theme.colorScheme.surface,
                  tabBar: TabBar(
                    controller: _tabs,
                    // Segmented pill control: coral selected segment.
                    dividerHeight: 0,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: ShapeDecoration(
                      color: theme.colorScheme.primary,
                      shape: AppRadii.pill,
                    ),
                    labelColor: theme.colorScheme.onPrimary,
                    unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                    labelStyle: theme.textTheme.labelLarge,
                    splashBorderRadius: BorderRadius.circular(999),
                    tabs: [
                      Tab(text: l10n.weight),
                      Tab(text: l10n.goals),
                      Tab(text: l10n.sessions),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabs,
            children: [
              _TabPage(
                name: 'weight',
                progress: progress,
                content: () =>
                    _WeightTab(entries: progress.weightLog, onAdd: _addWeight),
              ),
              _TabPage(
                name: 'goals',
                progress: progress,
                content: () => _GoalsTab(goals: progress.goals),
              ),
              _TabPage(
                name: 'sessions',
                progress: progress,
                content: () => _SessionsTab(sessions: progress.sessions),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabBarHeader extends SliverPersistentHeaderDelegate {
  const _TabBarHeader({required this.tabBar, required this.color});

  final TabBar tabBar;
  final Color color;

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.page,
    AppSpacing.xs,
    AppSpacing.page,
    AppSpacing.sm,
  );

  @override
  double get minExtent => tabBar.preferredSize.height + _padding.vertical + 8;

  @override
  double get maxExtent => minExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: _padding,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerLowest,
            shape: StadiumBorder(
              side: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Padding(padding: const EdgeInsets.all(4), child: tabBar),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_TabBarHeader old) =>
      old.tabBar != tabBar || old.color != color;
}

/// Weekly consistency (from logged sessions) plus headline numbers.
class _Overview extends StatelessWidget {
  const _Overview({required this.progress});

  final ProgressProvider progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final week = WeeklyActivity.from(
      progress.sessions,
      now: now,
      firstDayOfWeekIndex: MaterialLocalizations.of(
        context,
      ).firstDayOfWeekIndex,
    );
    final weight = progress.latestWeight;
    final change = progress.weightChange;
    final totalGoals = progress.goals.length;

    final changeText = change == null
        ? null
        : l10n.weightChangeLabel(
            '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
          );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.thisWeek, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            l10n.weekSummary(week.sessions, week.minutes),
            key: const Key('progress_week_summary'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          Row(
            children: [
              for (final day in week.days)
                Expanded(
                  child: _DayDot(
                    letter: DateFormat.E(locale).format(day),
                    name: DateFormat.EEEE(locale).format(day),
                    active: week.isActive(day),
                    isToday: day == today,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpacing.sm + 4),
          StatGrid(
            minTileWidth: 72,
            children: [
              _MiniStat(
                value: weight == null
                    ? '—'
                    : l10n.weightWithUnit(weight.toStringAsFixed(1)),
                label: l10n.latestWeight,
                detail: changeText,
              ),
              _MiniStat(
                value: l10n.goalsCompletedOf(
                  progress.completedGoals,
                  totalGoals,
                ),
                label: l10n.goalsCompleted,
              ),
              _MiniStat(
                value: '${progress.totalSessions}',
                label: l10n.totalSessions,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact headline number inside the overview card.
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label, this.detail});

  final String value;
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: theme.textTheme.titleMedium?.tabular),
          Text(label, style: muted),
          if (detail != null) Text(detail!, style: muted),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.letter,
    required this.name,
    required this.active,
    required this.isToday,
  });

  final String letter;
  final String name;
  final bool active;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: active ? l10n.weekDayActive(name) : l10n.weekDayInactive(name),
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            letter,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isToday ? scheme.primary : scheme.onSurfaceVariant,
              fontWeight: isToday ? FontWeight.w800 : null,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AnimatedContainer(
            duration: AppMotion.stateChange,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? scheme.secondary : scheme.surfaceContainerLow,
              border: isToday
                  ? Border.all(color: scheme.primary, width: 2)
                  : null,
            ),
            child: active
                ? Icon(Icons.check, size: 16, color: scheme.onSecondary)
                : null,
          ),
        ],
      ),
    );
  }
}

String _formatDate(BuildContext context, DateTime? date) {
  if (date == null) return '';
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.yMMMd(locale).add_Hm().format(date);
}

String _formatNumber(double value) {
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}

const _listPadding = EdgeInsets.fromLTRB(
  AppSpacing.page,
  AppSpacing.md,
  AppSpacing.page,
  96,
);

/// One tab of the Progress [NestedScrollView].
///
/// Starts with the [SliverOverlapInjector] matching the pinned TabBar, shows
/// loading / error (with retry) / [content], and supports pull-to-refresh in
/// every state.
class _TabPage extends StatelessWidget {
  const _TabPage({
    required this.name,
    required this.progress,
    required this.content,
  });

  final String name;
  final ProgressProvider progress;

  /// Builds the tab's sliver once data has loaded without error.
  final Widget Function() content;

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (progress.isLoading && !progress.hasLoaded) {
      body = const _FillSliver(child: LoadingView());
    } else if (progress.error != null) {
      body = _FillSliver(
        child: ErrorView(error: progress.error, onRetry: progress.load),
      );
    } else {
      body = content();
    }
    return RefreshIndicator(
      onRefresh: progress.load,
      child: CustomScrollView(
        key: PageStorageKey<String>('progress_$name'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverOverlapInjector(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
          body,
        ],
      ),
    );
  }
}

/// Centers [child] in the remaining space, growing (and scrolling) when the
/// child is taller, e.g. with large text.
class _FillSliver extends StatelessWidget {
  const _FillSliver({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(child: child),
    );
  }
}

class _WeightTab extends StatelessWidget {
  const _WeightTab({required this.entries, required this.onAdd});

  final List<WeightEntry> entries;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (entries.isEmpty) {
      return _FillSliver(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: AppCard(
            key: const Key('weight_empty'),
            padding: const EdgeInsets.all(AppSpacing.lg - AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(
                  icon: Icons.monitor_weight_outlined,
                  background: scheme.primaryContainer,
                  foreground: scheme.onPrimaryContainer,
                  size: 48,
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Text(
                  l10n.noWeightRecords,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.startMonitoringWeight,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  key: const Key('add_weight'),
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, kMinTouchTarget),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.registerWeight),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: _listPadding,
      sliver: SliverList.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final entry = entries[index];
          final previous = index + 1 < entries.length
              ? entries[index + 1]
              : null;
          final change = previous == null
              ? null
              : entry.weight - previous.weight;
          final changeText = change == null
              ? null
              : l10n.weightChangeLabel(
                  '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
                );
          return MergeSemantics(
            child: AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: Icons.monitor_weight_outlined,
                    background: scheme.primaryContainer,
                    foreground: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.weightWithUnit(entry.weight.toStringAsFixed(1)),
                          style: theme.textTheme.titleLarge?.tabular,
                        ),
                        Text(
                          _formatDate(context, entry.recordedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (entry.notes.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(entry.notes, style: theme.textTheme.bodyMedium),
                        ],
                        if (changeText != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          InfoPill(
                            icon: change! > 0
                                ? Icons.trending_up
                                : change < 0
                                ? Icons.trending_down
                                : Icons.trending_flat,
                            label: changeText,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab({required this.goals});

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (goals.isEmpty) {
      return _FillSliver(
        child: EmptyView(
          icon: Icons.flag_outlined,
          title: l10n.noGoals,
          subtitle: l10n.setGoalsToMeasureProgress,
        ),
      );
    }
    return SliverPadding(
      padding: _listPadding,
      sliver: SliverList.separated(
        itemCount: goals.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final goal = goals[index];
          final ratio = goal.targetValue > 0
              ? (goal.currentValue / goal.targetValue).clamp(0.0, 1.0)
              : null;
          return AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: CheckboxListTile(
              value: goal.isCompleted,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (value) async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await context.read<ProgressProvider>().setGoalCompleted(
                    goal.id,
                    completed: value ?? !goal.isCompleted,
                  );
                } on ApiException catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(errorText(l10n, e))),
                  );
                }
              },
              title: Text(
                goal.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  decoration: goal.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              subtitle: ratio != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.goalProgress(
                            _formatNumber(goal.currentValue),
                            _formatNumber(goal.targetValue),
                            goal.unit,
                          ),
                          style: theme.textTheme.bodyMedium?.tabular,
                        ),
                        const SizedBox(height: AppSpacing.xs + 2),
                        LinearProgressIndicator(
                          value: goal.isCompleted ? 1 : ratio,
                          minHeight: 6,
                          color: scheme.secondary,
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                        ),
                      ],
                    )
                  : (goal.description.isEmpty ? null : Text(goal.description)),
            ),
          );
        },
      ),
    );
  }
}

class _SessionsTab extends StatelessWidget {
  const _SessionsTab({required this.sessions});

  final List<WorkoutSession> sessions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (sessions.isEmpty) {
      return _FillSliver(
        child: EmptyView(
          icon: Icons.history,
          title: l10n.noSessionsYet,
          subtitle: l10n.completeWorkoutToSeeHistory,
        ),
      );
    }
    return SliverPadding(
      padding: _listPadding.copyWith(bottom: AppSpacing.lg),
      sliver: SliverList.separated(
        itemCount: sessions.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final session = sessions[index];
          return MergeSemantics(
            child: AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: Icons.fitness_center,
                    background: scheme.secondaryContainer,
                    foreground: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          // Stored with the catalog's English name; shown
                          // in the app language. Other names stay as-is.
                          BuiltinCatalog.workoutName(
                            session.workoutName,
                            Localizations.localeOf(context).languageCode,
                          ),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          _formatDate(context, session.completedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        InfoPill(
                          icon: Icons.local_fire_department_outlined,
                          label: l10n.sessionSummary(
                            session.durationMinutes,
                            session.caloriesBurned,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

double? _parsePositive(String? text) {
  final value = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
  if (value == null || value <= 0) return null;
  return value;
}

class _WeightDialog extends StatefulWidget {
  const _WeightDialog();

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  final _formKey = GlobalKey<FormState>();
  final _weight = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _weight.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FormDialog(
      title: l10n.registerWeight,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('weight_field'),
              controller: _weight,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.weight,
                hintText: l10n.weightHint,
                suffixText: l10n.weightUnit,
              ),
              validator: (v) =>
                  _parsePositive(v) == null ? l10n.invalidPositiveNumber : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.notesOptional),
            ),
          ],
        ),
      ),
      primaryAction: FilledButton(
        key: const Key('weight_save'),
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.of(
            context,
          ).pop((_parsePositive(_weight.text)!, _notes.text.trim()));
        },
        child: Text(l10n.save),
      ),
      secondaryAction: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.cancel),
      ),
    );
  }
}

class _GoalInput {
  const _GoalInput(this.title, this.description, this.target, this.unit);

  final String title;
  final String description;
  final double target;
  final String unit;
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog();

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _target = TextEditingController();
  final _unit = TextEditingController();

  @override
  void dispose() {
    for (final c in [_title, _description, _target, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // With large text the target and unit fields are too narrow side by
    // side, so they stack.
    final stackFields = MediaQuery.textScalerOf(context).scale(10) > 13;
    final target = TextFormField(
      controller: _target,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: l10n.targetValue),
      validator: (v) {
        if ((v ?? '').trim().isEmpty) return null;
        return _parsePositive(v) == null ? l10n.invalidPositiveNumber : null;
      },
    );
    final unit = TextFormField(
      controller: _unit,
      decoration: InputDecoration(labelText: l10n.unit),
    );
    return FormDialog(
      title: l10n.newGoal,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('goal_title'),
              controller: _title,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.goalTitle),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.fieldRequired : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: InputDecoration(labelText: l10n.descriptionOptional),
            ),
            const SizedBox(height: 12),
            if (stackFields) ...[
              target,
              const SizedBox(height: 12),
              unit,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: target),
                  const SizedBox(width: 12),
                  SizedBox(width: 96, child: unit),
                ],
              ),
          ],
        ),
      ),
      primaryAction: FilledButton(
        key: const Key('goal_save'),
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.of(context).pop(
            _GoalInput(
              _title.text.trim(),
              _description.text.trim(),
              _parsePositive(_target.text) ?? 0,
              _unit.text.trim(),
            ),
          );
        },
        child: Text(l10n.save),
      ),
      secondaryAction: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.cancel),
      ),
    );
  }
}
