import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/routines/presentation/routine_detail_screen.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RoutinesScreen extends StatefulWidget {
  const RoutinesScreen({super.key});

  @override
  State<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends State<RoutinesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WorkoutProvider>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<WorkoutProvider>();

    Widget body;
    if (provider.isLoading && provider.workouts.isEmpty) {
      body = const LoadingView();
    } else if (provider.error != null) {
      body = ErrorView(
        error: provider.error,
        onRetry: () => provider.load(category: provider.category),
      );
    } else if (provider.workouts.isEmpty) {
      body = EmptyView(
        icon: Icons.fitness_center,
        title: provider.category == null
            ? l10n.noRoutinesYet
            : l10n.noWorkoutsInCategory,
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: provider.workouts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final workout = provider.workouts[index];
          final details = [
            if (workout.durationMinutes > 0)
              l10n.minutesShort(workout.durationMinutes),
            if (workout.difficulty.isNotEmpty) workout.difficulty,
            if (workout.category.isNotEmpty) workout.category,
          ].join(' · ');
          return Card(
            child: ListTile(
              leading: const Icon(Icons.directions_run, size: 32),
              title: Text(workout.name),
              subtitle: details.isEmpty ? null : Text(details),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RoutineDetailScreen(
                    workoutId: workout.id,
                    title: workout.name,
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.routines)),
      body: Column(
        children: [
          if (provider.categories.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _CategoryChip(
                    label: l10n.all,
                    selected: provider.category == null,
                    onSelected: () => provider.load(),
                  ),
                  for (final category in provider.categories)
                    _CategoryChip(
                      label: category,
                      selected: provider.category == category,
                      onSelected: () => provider.load(category: category),
                    ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.load(category: provider.category),
              child: body is ListView
                  ? body
                  : LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight,
                          child: body,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}
