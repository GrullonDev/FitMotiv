import 'package:dio/dio.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/dio_factory.dart';
import 'package:fit_motiv/core/session/session_expiry_notifier.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:fit_motiv/features/auth/data/auth_api_datasource.dart';
import 'package:fit_motiv/features/auth/data/auth_repository_impl.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/data/progress_api_datasource.dart';
import 'package:fit_motiv/features/progress/domain/progress_models.dart';
import 'package:fit_motiv/features/routines/data/workout_api_datasource.dart';
import 'package:fit_motiv/features/routines/domain/workout.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

/// Registers the production object graph. Widgets never touch [Dio];
/// they receive repositories through `FitMotivApp`.
Future<void> configureDependencies({
  required AppConfig config,
  required LocaleController localeController,
  TokenStorage? tokenStorage,
}) async {
  await sl.reset();

  sl.registerSingleton<AppConfig>(config);
  sl.registerSingleton<LocaleController>(localeController);
  sl.registerSingleton<SessionExpiryNotifier>(SessionExpiryNotifier());
  sl.registerLazySingleton<TokenStorage>(
    () => tokenStorage ?? SecureTokenStorage(),
  );
  sl.registerLazySingleton<Dio>(
    () => createDio(
      config: config,
      tokenStorage: sl<TokenStorage>(),
      languageTag: () => sl<LocaleController>().languageTag,
      onSessionExpired: sl<SessionExpiryNotifier>().notifyExpired,
    ),
  );
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(sl<Dio>(), isConfigured: config.isConfigured),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      datasource: AuthApiDatasource(sl<ApiClient>()),
      tokenStorage: sl<TokenStorage>(),
    ),
  );
  sl.registerLazySingleton<WorkoutRepository>(
    () => WorkoutApiDatasource(
      sl<ApiClient>(),
      languageCode: () => sl<LocaleController>().languageTag,
    ),
  );
  sl.registerLazySingleton<ProgressRepository>(
    () => ProgressApiDatasource(sl<ApiClient>()),
  );
  sl.registerLazySingleton<WaterRepository>(
    () => WaterApiDatasource(sl<ApiClient>()),
  );
  sl.registerLazySingleton<QuoteRepository>(
    () => QuoteApiRepository(sl<ApiClient>()),
  );
}
