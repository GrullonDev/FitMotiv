import 'package:fit_motiv/core/l10n/error_text.dart';
import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_session_controller.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class WorkoutPlayerScreen extends StatefulWidget {
  const WorkoutPlayerScreen({super.key, required this.workout});

  final Workout workout;

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late final WorkoutSessionController _controller;
  late final ProgressProvider _progress;

  @override
  void initState() {
    super.initState();
    _progress = context.read<ProgressProvider>();
    _controller = WorkoutSessionController(
      workout: widget.workout,
      progress: context.read<ProgressRepository>(),
    )..addListener(_onChanged);
    _controller.start();
  }

  SaveState _lastSaveState = SaveState.idle;

  void _onChanged() {
    final state = _controller.saveState;
    if (state != _lastSaveState && state == SaveState.saved) {
      _progress.refreshIfLoaded();
    }
    _lastSaveState = state;
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  Future<bool> _confirmQuit() async {
    if (_controller.phase == WorkoutPhase.completed) return true;
    final l10n = AppLocalizations.of(context)!;
    final quit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.quitWorkout),
        content: Text(l10n.quitWorkoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.quit),
          ),
        ],
      ),
    );
    return quit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<WorkoutSessionController>.value(
      value: _controller,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          if (await _confirmQuit()) navigator.pop();
        },
        child: Scaffold(
          appBar: AppBar(title: Text(widget.workout.name)),
          body: const SafeArea(child: _PlayerBody()),
        ),
      ),
    );
  }
}

class _PlayerBody extends StatelessWidget {
  const _PlayerBody();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final session = context.watch<WorkoutSessionController>();

    if (session.phase == WorkoutPhase.completed) {
      return const _CompletedView();
    }

    final exercise = session.current;
    final isRest = session.phase == WorkoutPhase.rest;
    final showsTimer = isRest || exercise.isTimeBased;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: session.overallProgress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 8),
          Text(
            '${session.index + 1} / ${session.exercises.length}',
            style: theme.textTheme.bodyMedium?.tabular,
          ),
          const Spacer(),
          Text(
            isRest ? l10n.rest : exercise.name,
            key: const Key('player_title'),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (showsTimer)
            SizedBox.square(
              dimension: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: session.phaseProgress,
                    strokeWidth: 10,
                  ),
                  Center(
                    child: Text(
                      '${session.remainingSeconds}',
                      key: const Key('player_timer'),
                      style: theme.textTheme.displayMedium?.tabular,
                    ),
                  ),
                ],
              ),
            )
          else if (exercise.reps != null && exercise.reps! > 0)
            Text(
              l10n.repsCount(exercise.reps!),
              key: const Key('player_reps'),
              style: theme.textTheme.displaySmall?.tabular,
            ),
          const SizedBox(height: 16),
          if (isRest && session.next != null)
            Text(l10n.nextExercise(session.next!.name))
          else if (exercise.description.isNotEmpty)
            Text(exercise.description, textAlign: TextAlign.center),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.outlined(
                tooltip: l10n.previous,
                onPressed: session.index == 0 ? null : session.previous,
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton.filledTonal(
                key: const Key('player_pause'),
                tooltip: session.isPaused ? l10n.resume : l10n.pause,
                iconSize: 36,
                onPressed: session.togglePause,
                icon: Icon(session.isPaused ? Icons.play_arrow : Icons.pause),
              ),
              IconButton.filled(
                key: const Key('player_next'),
                tooltip: isRest ? l10n.skipRest : l10n.done,
                onPressed: session.advance,
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompletedView extends StatelessWidget {
  const _CompletedView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final session = context.watch<WorkoutSessionController>();

    Widget status;
    switch (session.saveState) {
      case SaveState.idle:
      case SaveState.saving:
        status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(l10n.savingSession),
          ],
        );
      case SaveState.saved:
        status = Text(l10n.sessionSaved, key: const Key('session_saved'));
      case SaveState.failed:
        status = InlineError(
          message:
              '${l10n.sessionSaveFailed} ${errorText(l10n, session.saveError)}',
          onRetry: session.saveSession,
        );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events, size: 80, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            l10n.workoutCompletedMsg,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '${l10n.minutesShort(session.durationMinutes)} · '
            '${l10n.estimatedCalories(session.estimatedCalories)}',
          ),
          const SizedBox(height: 24),
          status,
          const SizedBox(height: 24),
          FilledButton(
            onPressed: session.saveState == SaveState.saving
                ? null
                : () => Navigator.of(context).pop(),
            child: Text(l10n.finish),
          ),
        ],
      ),
    );
  }
}
