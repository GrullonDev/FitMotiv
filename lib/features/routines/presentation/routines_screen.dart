import 'package:fit_motiv/core/theme/app_tokens.dart';
import 'package:fit_motiv/core/widgets/app_components.dart';
import 'package:fit_motiv/core/widgets/state_views.dart';
import 'package:fit_motiv/features/home/presentation/header_avatar.dart';
import 'package:fit_motiv/features/routines/domain/builtin_catalog.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/routine_card.dart';
import 'package:fit_motiv/features/routines/presentation/routine_detail_screen.dart';
import 'package:fit_motiv/features/routines/presentation/workout_labels.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Workouts explorer: text search and level filter run on the loaded
/// catalog; the category filter is applied by the API
/// (`WorkoutProvider.load(category:)`).
class RoutinesScreen extends StatefulWidget {
  const RoutinesScreen({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends State<RoutinesScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _level;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WorkoutProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String value) => setState(() => _query = value);

  void _clearFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _level = null;
    });
    final provider = context.read<WorkoutProvider>();
    if (provider.category != null) provider.load();
  }

  bool _matches(AppLocalizations l10n, Workout w) {
    if (_level != null && w.difficulty != _level) return false;
    final terms = foldForSearch(
      _query,
    ).split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    if (terms.isEmpty) return true;
    final language = Localizations.localeOf(context).languageCode;
    // Localized and API (English) text both match, so a routine is found by
    // either name whatever the app language.
    final haystack = foldForSearch(
      [
        w.name,
        w.sourceName,
        w.description,
        w.category,
        categoryLabel(l10n, w.category),
        w.difficulty,
        difficultyLabel(l10n, w.difficulty),
        ...w.equipment,
        for (final item in w.equipment)
          BuiltinCatalog.equipmentName(item, language),
      ].join(' '),
    );
    return terms.every(haystack.contains);
  }

  void _open(Workout workout) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RoutineDetailScreen(workoutId: workout.id, title: workout.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final provider = context.watch<WorkoutProvider>();

    final levels =
        {
            ...provider.workouts
                .map((w) => w.difficulty)
                .where((d) => d.isNotEmpty),
            ?_level,
          }.toList()
          ..sort((a, b) => difficultyLevel(a).compareTo(difficultyLevel(b)));
    final visible = [
      for (final w in provider.workouts)
        if (_matches(l10n, w)) w,
    ];
    final filtering = _query.trim().isNotEmpty || _level != null;

    final Widget content;
    if (provider.isLoading && provider.workouts.isEmpty) {
      content = const SliverFillRemaining(
        hasScrollBody: false,
        child: LoadingView(),
      );
    } else if (provider.error != null) {
      content = SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorView(
          error: provider.error,
          onRetry: () => provider.load(category: provider.category),
        ),
      );
    } else if (provider.workouts.isEmpty) {
      content = SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyView(
          icon: Icons.fitness_center,
          title: provider.category == null
              ? l10n.noRoutinesYet
              : l10n.noWorkoutsInCategory,
        ),
      );
    } else if (visible.isEmpty) {
      content = SliverFillRemaining(
        hasScrollBody: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyView(
              icon: Icons.search_off,
              title: l10n.noSearchResults,
              subtitle: l10n.noSearchResultsHint,
            ),
            OutlinedButton(
              key: const Key('routines_clear_filters'),
              onPressed: _clearFilters,
              child: Text(l10n.clearFilters),
            ),
          ],
        ),
      );
    } else {
      content = SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm + 2),
          itemBuilder: (context, index) => RoutineCard(
            workout: visible[index],
            onTap: () => _open(visible[index]),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => provider.load(category: provider.category),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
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
                      title: l10n.routines,
                      subtitle: l10n.routinesSubtitle,
                      trailing: HeaderAvatar(onTap: widget.onOpenProfile),
                    ),
                    const SizedBox(height: AppSpacing.md - AppSpacing.xs),
                    TextField(
                      key: const Key('routine_search'),
                      controller: _search,
                      onChanged: _setQuery,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        isDense: true,
                        border: _pillBorder(scheme.outline),
                        // outline keeps the field boundary above 3:1 on the fill.
                        enabledBorder: _pillBorder(scheme.outline),
                        focusedBorder: _pillBorder(scheme.primary, width: 2),
                        hintText: l10n.searchWorkouts,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.clearSearch,
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  _setQuery('');
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.categories.isNotEmpty)
                SliverToBoxAdapter(
                  child: _ChipRow(
                    label: l10n.filterByCategory,
                    children: [
                      _FilterChoice(
                        label: l10n.all,
                        selected: provider.category == null,
                        onSelected: () => provider.load(),
                      ),
                      for (final category in provider.categories)
                        _FilterChoice(
                          label: categoryLabel(l10n, category),
                          selected: provider.category == category,
                          onSelected: () => provider.load(category: category),
                        ),
                    ],
                  ),
                ),
              if (levels.length > 1 || _level != null)
                SliverToBoxAdapter(
                  child: _ChipRow(
                    label: l10n.filterByLevel,
                    children: [
                      _FilterChoice(
                        label: l10n.anyLevel,
                        selected: _level == null,
                        onSelected: () => setState(() => _level = null),
                      ),
                      for (final level in levels)
                        _FilterChoice(
                          label: difficultyLabel(l10n, level),
                          selected: _level == level,
                          onSelected: () => setState(() => _level = level),
                        ),
                    ],
                  ),
                ),
              if (provider.error == null &&
                  provider.workouts.isNotEmpty &&
                  visible.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Semantics(
                      liveRegion: filtering,
                      child: Text(
                        l10n.workoutsFound(visible.length),
                        key: const Key('routines_count'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              content,
            ],
          ),
        ),
      ),
    );
  }
}

OutlineInputBorder _pillBorder(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: color, width: width),
    );

/// Horizontally scrolling filter row with an accessible group label.
class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page - AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: Row(children: children),
      ),
    );
  }
}

class _FilterChoice extends StatelessWidget {
  const _FilterChoice({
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}
