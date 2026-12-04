import 'package:fit_motiv/features/dashboard/presentation/dashboard_screen.dart';
import 'package:fit_motiv/features/profile/presentation/profile_screen.dart';
import 'package:fit_motiv/features/progress/presentation/progress_screen.dart';
import 'package:fit_motiv/features/routines/presentation/routines_screen.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Signed-in shell. Scope: dashboard, routines, progress, profile.
/// (Community, nutrition plans, rewards and the assistant are out of scope
/// for the core recovery and intentionally not wired.)
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pages = [
      DashboardScreen(
        onOpenRoutines: () => _select(1),
        onOpenProgress: () => _select(2),
        onOpenProfile: () => _select(3),
      ),
      RoutinesScreen(onOpenProfile: () => _select(3)),
      ProgressScreen(onOpenProfile: () => _select(3)),
      const ProfileScreen(),
    ];
    // Android Back (and the predictive back gesture) returns to Home from
    // another tab before leaving the app.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: DecoratedBox(
          // Top rule so the bar stays distinct from content in both themes.
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: l10n.home,
              ),
              NavigationDestination(
                icon: const Icon(Icons.directions_run_outlined),
                selectedIcon: const Icon(Icons.directions_run),
                label: l10n.routines,
              ),
              NavigationDestination(
                icon: const Icon(Icons.trending_up_outlined),
                selectedIcon: const Icon(Icons.trending_up),
                label: l10n.progress,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                label: l10n.profile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
