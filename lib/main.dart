import 'package:fit_motiv/core/app/app.dart';
import 'package:fit_motiv/core/app/licenses.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/di/injection_container.dart';
import 'package:fit_motiv/core/session/session_expiry_notifier.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicenses();

  final config = AppConfig.fromEnvironment();
  await configureDependencies(config: config);

  runApp(
    FitMotivApp(
      config: config,
      authRepository: sl<AuthRepository>(),
      workoutRepository: sl<WorkoutRepository>(),
      progressRepository: sl<ProgressRepository>(),
      waterRepository: sl<WaterRepository>(),
      quoteRepository: sl<QuoteRepository>(),
      sessionExpiry: sl<SessionExpiryNotifier>(),
    ),
  );
}
