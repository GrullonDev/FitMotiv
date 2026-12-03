import 'package:fit_motiv/core/app/app_routes.dart';
import 'package:fit_motiv/core/app/app_theme.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/session/session_expiry_notifier.dart';
import 'package:fit_motiv/core/state/user_scoped.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/auth/presentation/auth_provider.dart';
import 'package:fit_motiv/features/auth/presentation/login_screen.dart';
import 'package:fit_motiv/features/auth/presentation/register_screen.dart';
import 'package:fit_motiv/features/auth/presentation/splash_screen.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/dashboard/presentation/dashboard_provider.dart';
import 'package:fit_motiv/features/home/presentation/home_shell.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/hydration/presentation/hydration_provider.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/progress/presentation/progress_provider.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:fit_motiv/features/routines/presentation/workout_provider.dart';
import 'package:fit_motiv/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Root widget. Repositories are injected so tests can pass fakes.
class FitMotivApp extends StatefulWidget {
  const FitMotivApp({
    super.key,
    required this.config,
    required this.authRepository,
    required this.workoutRepository,
    required this.progressRepository,
    required this.waterRepository,
    required this.quoteRepository,
    required this.sessionExpiry,
    this.localeController,
    this.locale,
  });

  final AppConfig config;
  final AuthRepository authRepository;
  final WorkoutRepository workoutRepository;
  final ProgressRepository progressRepository;
  final WaterRepository waterRepository;
  final QuoteRepository quoteRepository;
  final SessionExpiryNotifier sessionExpiry;

  /// App language (Profile > Language). When null, a non-persistent
  /// controller in system mode is created.
  final LocaleController? localeController;

  /// Device locale to resolve in system mode when [localeController] is
  /// null (tests); null reads the platform locales.
  final Locale? locale;

  @override
  State<FitMotivApp> createState() => _FitMotivAppState();
}

class _FitMotivAppState extends State<FitMotivApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _routeTracker = RouteTracker();

  late final AuthProvider _auth;
  late final WorkoutProvider _workouts;
  late final ProgressProvider _progress;
  late final HydrationProvider _hydration;
  late final DashboardProvider _dashboard;
  late final LocaleController _language;
  late final bool _ownsLanguage;
  bool _wasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _ownsLanguage = widget.localeController == null;
    final deviceLocale = widget.locale;
    _language =
        widget.localeController ??
        LocaleController(
          store: MemoryLanguageStore(),
          deviceLocales: deviceLocale == null ? null : () => [deviceLocale],
        );
    _language.localeChanges.addListener(_onLocaleChanged);
    WidgetsBinding.instance.addObserver(this);
    _auth = AuthProvider(repository: widget.authRepository)
      ..addListener(_onAuthChanged);
    _workouts = WorkoutProvider(repository: widget.workoutRepository);
    _progress = ProgressProvider(repository: widget.progressRepository);
    _hydration = HydrationProvider(repository: widget.waterRepository);
    _dashboard = DashboardProvider(
      quotes: widget.quoteRepository,
      workouts: widget.workoutRepository,
    );
    widget.sessionExpiry.addListener(_onSessionExpired);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _language.localeChanges.removeListener(_onLocaleChanged);
    if (_ownsLanguage) _language.dispose();
    widget.sessionExpiry.removeListener(_onSessionExpired);
    _auth
      ..removeListener(_onAuthChanged)
      ..dispose();
    _workouts.dispose();
    _progress.dispose();
    _hydration.dispose();
    _dashboard.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) =>
      _language.deviceLocalesChanged();

  /// Back in the foreground after local midnight: show the new day's quote.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _dashboard.refreshQuoteForToday();
  }

  /// Data fetched in the previous language is reloaded; responses still in
  /// flight for it are discarded by the providers.
  void _onLocaleChanged() {
    _workouts.refreshForLocale();
    _dashboard.refreshForLocale();
  }

  void _onAuthChanged() {
    final isAuthenticated = _auth.isAuthenticated;
    if (_wasAuthenticated && !isAuthenticated) {
      for (final state in <UserScoped>[
        _progress,
        _hydration,
        _dashboard,
        _workouts,
      ]) {
        state.resetForSignOut();
      }
    }
    _wasAuthenticated = isAuthenticated;
  }

  void _onSessionExpired() {
    // A user-initiated logout already navigates to login; a rejected refresh
    // during it is not a "session expired" event for the user.
    if (_auth.isLoggingOut) return;
    _auth.onSessionExpired();
    // On public routes (splash/login/register) nothing to tear down. The
    // splash shows the notice itself when startup validation rejects the
    // stored session, so it appears exactly once.
    final current = _routeTracker.current;
    if (current != null && AppRoutes.public.contains(current)) return;
    _navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
    final context = _navigatorKey.currentContext;
    if (context != null) {
      final l10n = AppLocalizations.of(context);
      if (l10n != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(l10n.errorUnauthorized)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppConfig>.value(value: widget.config),
        ChangeNotifierProvider<LocaleController>.value(value: _language),
        Provider<ProgressRepository>.value(value: widget.progressRepository),
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<WorkoutProvider>.value(value: _workouts),
        ChangeNotifierProvider<ProgressProvider>.value(value: _progress),
        ChangeNotifierProvider<HydrationProvider>.value(value: _hydration),
        ChangeNotifierProvider<DashboardProvider>.value(value: _dashboard),
      ],
      child: Consumer<LocaleController>(
        builder: (context, language, _) => _buildApp(language.locale),
      ),
    );
  }

  Widget _buildApp(Locale locale) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: kDebugMode,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      navigatorObservers: [_routeTracker],
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      // material_ui ships its own Material/Cupertino/Widgets delegates; the
      // legacy flutter_localizations delegates target package:flutter's
      // deprecated Material types and must not be used here.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.home: (_) => const HomeShell(),
      },
    );
  }
}
