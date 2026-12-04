import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_player_screen.dart';
import 'package:fit_motiv/features/routines/presentation/workout_labels.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RoutineDetailScreen extends StatefulWidget {
  const RoutineDetailScreen({
    super.key,
    required this.workoutId,
    required this.title,
  });

  final String workoutId;
  final String title;

  @override
  State<RoutineDetailScreen> createState() => _RoutineDetailScreenState();
}

class _RoutineDetailScreenState extends State<RoutineDetailScreen> {
  late Future<Workout> _future;
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // First build and every language change: fetch the detail in the
    // current language (Accept-Language) instead of keeping the old one.
    final locale = Localizations.localeOf(context);
    if (locale != _locale) {
      _locale = locale;
      _future = _load();
    }
  }

  Future<Workout> _load() =>
      context.read<WorkoutProvider>().loadDetail(widget.workoutId);

  void _retry() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        // Follows the loaded workout, so it changes with the app language.
        title: FutureBuilder<Workout>(
          future: _future,
          builder: (context, snapshot) =>
              Text(snapshot.data?.name ?? widget.title),
        ),
      ),
      body: FutureBuilder<Workout>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error, onRetry: _retry);
          }
          final workout = snapshot.requireData;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (workout.description.isNotEmpty) ...[
                      Text(
                        workout.description,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (workout.durationMinutes > 0)
                          Chip(
                            avatar: const Icon(Icons.timer_outlined, size: 18),
                            label: Text(
                              l10n.minutesShort(workout.durationMinutes),
                            ),
                          ),
                        Chip(
                          avatar: const Icon(Icons.list, size: 18),
                          label: Text(
                            l10n.exercisesCount(workout.exercises.length),
                          ),
                        ),
                        if (workout.difficulty.isNotEmpty)
                          Chip(
                            label: Text(
                              difficultyLabel(l10n, workout.difficulty),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (workout.exercises.isEmpty)
                      EmptyView(
                        icon: Icons.fitness_center,
                        title: l10n.noExercises,
                      )
                    else
                      for (final (i, exercise) in workout.exercises.indexed)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(child: Text('${i + 1}')),
                            title: Text(exercise.name),
                            subtitle: exercise.description.isEmpty
                                ? null
                                : Text(
                                    exercise.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            trailing: exercise.isTimeBased
                                ? Text(l10n.secondsCount(exercise.seconds!))
                                : exercise.reps != null && exercise.reps! > 0
                                ? Text(l10n.repsCount(exercise.reps!))
                                : null,
                          ),
                        ),
                  ],
                ),
              ),
              if (workout.exercises.isNotEmpty)
                SafeArea(
                  minimum: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    key: const Key('start_workout'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WorkoutPlayerScreen(workout: workout),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(l10n.startWorkout),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
