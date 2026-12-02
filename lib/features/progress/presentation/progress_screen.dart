import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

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
    final progress = context.watch<ProgressProvider>();

    Widget tabBody(Widget Function() builder) {
      if (progress.isLoading && !progress.hasLoaded) return const LoadingView();
      if (progress.error != null) {
        return ErrorView(error: progress.error, onRetry: progress.load);
      }
      return RefreshIndicator(onRefresh: progress.load, child: builder());
    }

    final fab = switch (_tabs.index) {
      0 => FloatingActionButton.extended(
        key: const Key('add_weight'),
        onPressed: progress.hasLoaded ? _addWeight : null,
        icon: const Icon(Icons.add),
        label: Text(l10n.registerWeight),
      ),
      1 => FloatingActionButton.extended(
        key: const Key('add_goal'),
        onPressed: progress.hasLoaded ? _addGoal : null,
        icon: const Icon(Icons.add),
        label: Text(l10n.newGoal),
      ),
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.progress),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: l10n.weight),
            Tab(text: l10n.goals),
            Tab(text: l10n.sessions),
          ],
        ),
      ),
      floatingActionButton: fab,
      body: TabBarView(
        controller: _tabs,
        children: [
          tabBody(() => _WeightTab(entries: progress.weightLog)),
          tabBody(() => _GoalsTab(goals: progress.goals)),
          tabBody(() => _SessionsTab(sessions: progress.sessions)),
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

/// Wraps empty states so pull-to-refresh still works.
class _ScrollableEmpty extends StatelessWidget {
  const _ScrollableEmpty({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(height: constraints.maxHeight, child: child),
      ),
    );
  }
}

class _WeightTab extends StatelessWidget {
  const _WeightTab({required this.entries});

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (entries.isEmpty) {
      return _ScrollableEmpty(
        child: EmptyView(
          icon: Icons.monitor_weight_outlined,
          title: l10n.noWeightRecords,
          subtitle: l10n.startMonitoringWeight,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final previous = index + 1 < entries.length ? entries[index + 1] : null;
        final change = previous == null ? null : entry.weight - previous.weight;
        final changeText = change == null
            ? null
            : l10n.weightChangeLabel(
                '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
              );
        return Card(
          child: ListTile(
            leading: const Icon(Icons.monitor_weight_outlined),
            title: Text(l10n.weightWithUnit(entry.weight.toStringAsFixed(1))),
            subtitle: Text(
              [
                _formatDate(context, entry.recordedAt),
                if (entry.notes.isNotEmpty) entry.notes,
              ].where((s) => s.isNotEmpty).join('\n'),
            ),
            trailing: changeText == null
                ? null
                : Text(changeText, textAlign: TextAlign.end),
            isThreeLine: entry.notes.isNotEmpty,
          ),
        );
      },
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab({required this.goals});

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (goals.isEmpty) {
      return _ScrollableEmpty(
        child: EmptyView(
          icon: Icons.flag_outlined,
          title: l10n.noGoals,
          subtitle: l10n.setGoalsToMeasureProgress,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: goals.length,
      itemBuilder: (context, index) {
        final goal = goals[index];
        return Card(
          child: CheckboxListTile(
            value: goal.isCompleted,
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
              style: goal.isCompleted
                  ? const TextStyle(decoration: TextDecoration.lineThrough)
                  : null,
            ),
            subtitle: goal.targetValue > 0
                ? Text(
                    l10n.goalProgress(
                      _formatNumber(goal.currentValue),
                      _formatNumber(goal.targetValue),
                      goal.unit,
                    ),
                  )
                : (goal.description.isEmpty ? null : Text(goal.description)),
          ),
        );
      },
    );
  }
}

class _SessionsTab extends StatelessWidget {
  const _SessionsTab({required this.sessions});

  final List<WorkoutSession> sessions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (sessions.isEmpty) {
      return _ScrollableEmpty(
        child: EmptyView(
          icon: Icons.history,
          title: l10n.noSessionsYet,
          subtitle: l10n.completeWorkoutToSeeHistory,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.fitness_center),
            title: Text(session.workoutName),
            subtitle: Text(_formatDate(context, session.completedAt)),
            trailing: Text(
              l10n.sessionSummary(
                session.durationMinutes,
                session.caloriesBurned,
              ),
            ),
          ),
        );
      },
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
    return AlertDialog(
      title: Text(l10n.registerWeight),
      content: Form(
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('weight_save'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(
              context,
            ).pop((_parsePositive(_weight.text)!, _notes.text.trim()));
          },
          child: Text(l10n.save),
        ),
      ],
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
    return AlertDialog(
      title: Text(l10n.newGoal),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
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
                decoration: InputDecoration(
                  labelText: l10n.descriptionOptional,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _target,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: l10n.targetValue),
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) return null;
                        return _parsePositive(v) == null
                            ? l10n.invalidPositiveNumber
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 96,
                    child: TextFormField(
                      controller: _unit,
                      decoration: InputDecoration(labelText: l10n.unit),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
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
      ],
    );
  }
}
