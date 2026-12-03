// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'FitMotiv';

  @override
  String get appTagline => 'Tu viaje fitness';

  @override
  String get devEnvironment => 'Entorno DEV';

  @override
  String get loading => 'Cargando...';

  @override
  String get retry => 'Reintentar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get add => 'Agregar';

  @override
  String get errorNetwork =>
      'No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get errorTimeout =>
      'El servidor tardó demasiado en responder. Inténtalo de nuevo.';

  @override
  String get errorServer =>
      'El servidor tuvo un problema. Inténtalo más tarde.';

  @override
  String get errorUnauthorized => 'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get errorInvalidCredentials => 'Correo o contraseña incorrectos.';

  @override
  String get errorNotConfigured =>
      'La app no está configurada: falta API_URL en esta compilación.';

  @override
  String get errorRateLimited =>
      'Demasiadas solicitudes. Espera un momento e inténtalo de nuevo.';

  @override
  String get errorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get sessionCheckFailed => 'No pudimos verificar tu sesión.';

  @override
  String get signInAgain => 'Iniciar sesión de nuevo';

  @override
  String get signIn => 'Iniciar Sesión';

  @override
  String get signUp => 'Registrarse';

  @override
  String get email => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get confirmPassword => 'Confirmar Contraseña';

  @override
  String get fullName => 'Nombre Completo';

  @override
  String get usernameOptional => 'Nombre de usuario (opcional)';

  @override
  String get username => 'Nombre de usuario';

  @override
  String get noAccount => '¿No tienes una cuenta?';

  @override
  String get haveAccount => '¿Ya tienes una cuenta?';

  @override
  String get welcomeBack => 'Bienvenido de nuevo';

  @override
  String get loginSubtitle => 'Inicia sesión para continuar tu entrenamiento.';

  @override
  String get createYourAccount => 'Crea tu cuenta';

  @override
  String get joinFitMotivSubtitle =>
      'Únete a FitMotiv y comienza tu viaje fitness hoy';

  @override
  String get fieldRequired => 'Este campo es obligatorio';

  @override
  String get invalidEmail => 'Ingresa un correo válido';

  @override
  String get passwordRules =>
      'Mínimo 8 caracteres, con una mayúscula, una minúscula y un número.';

  @override
  String get passwordsDoNotMatch => 'Las contraseñas no coinciden';

  @override
  String get accountCreatedMessage =>
      'Cuenta creada. Ya puedes iniciar sesión.';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get logoutConfirm => '¿Quieres cerrar sesión?';

  @override
  String get home => 'Inicio';

  @override
  String get routines => 'Rutinas';

  @override
  String get progress => 'Progreso';

  @override
  String get profile => 'Perfil';

  @override
  String greeting(String name) {
    return '¡Hola, $name!';
  }

  @override
  String get quoteOfTheDay => 'Frase del Día';

  @override
  String get workoutOfTheDay => 'Entrenamiento del Día';

  @override
  String get noWorkoutOfDay => 'Aún no hay entrenamiento del día';

  @override
  String get yourProgress => 'Tu progreso';

  @override
  String get latestWeight => 'Último peso';

  @override
  String get workoutsCompleted => 'Entrenamientos';

  @override
  String get activeGoals => 'Metas activas';

  @override
  String get viewWorkout => 'Ver entrenamiento';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String get waterTracker => 'Control de Agua';

  @override
  String waterCount(int count, int target) {
    return '$count de $target vasos';
  }

  @override
  String get waterReached => '¡Meta alcanzada! Mantente hidratado.';

  @override
  String get addGlass => 'Agregar un vaso';

  @override
  String get removeGlass => 'Quitar un vaso';

  @override
  String get all => 'Todo';

  @override
  String get noRoutinesYet => 'Aún no hay rutinas';

  @override
  String get noWorkoutsInCategory => 'No hay entrenamientos en esta categoría';

  @override
  String exercisesCount(int count) {
    return '$count ejercicios';
  }

  @override
  String get startWorkout => 'Empezar Entrenamiento';

  @override
  String get noExercises => 'Este entrenamiento aún no tiene ejercicios.';

  @override
  String repsCount(int count) {
    return '$count reps';
  }

  @override
  String secondsCount(int count) {
    return '$count s';
  }

  @override
  String get rest => 'DESCANSO';

  @override
  String nextExercise(String name) {
    return 'Siguiente: $name';
  }

  @override
  String get pause => 'Pausar';

  @override
  String get resume => 'Reanudar';

  @override
  String get done => 'Hecho';

  @override
  String get skipRest => 'Saltar descanso';

  @override
  String get previous => 'Anterior';

  @override
  String get quitWorkout => '¿Salir del entrenamiento?';

  @override
  String get quitWorkoutConfirm => 'Se perderá tu progreso de esta sesión.';

  @override
  String get quit => 'Salir';

  @override
  String get workoutCompletedMsg => '¡Entrenamiento completado con éxito!';

  @override
  String get savingSession => 'Guardando sesión...';

  @override
  String get sessionSaved => 'Sesión guardada en tu progreso.';

  @override
  String get sessionSaveFailed => 'No se pudo guardar la sesión.';

  @override
  String estimatedCalories(int count) {
    return '~$count kcal (estimado)';
  }

  @override
  String get finish => 'Finalizar';

  @override
  String get weight => 'Peso';

  @override
  String get goals => 'Metas';

  @override
  String get sessions => 'Sesiones';

  @override
  String get registerWeight => 'Registrar Peso';

  @override
  String get weightHint => 'ej. 160.5';

  @override
  String get notesOptional => 'Notas (opcional)';

  @override
  String get invalidPositiveNumber => 'Ingresa un número mayor que 0';

  @override
  String get noWeightRecords => 'Sin registros de peso';

  @override
  String get startMonitoringWeight =>
      'Empieza a monitorear tu peso para ver el progreso.';

  @override
  String get weightUnit => 'lb';

  @override
  String weightWithUnit(String weight) {
    return '$weight lb';
  }

  @override
  String weightChangeLabel(String change) {
    return '$change lb desde el registro anterior';
  }

  @override
  String get newGoal => 'Nueva Meta';

  @override
  String get goalTitle => 'Título';

  @override
  String get descriptionOptional => 'Descripción (opcional)';

  @override
  String get targetValue => 'Valor objetivo';

  @override
  String get unit => 'Unidad';

  @override
  String get noGoals => 'Sin metas';

  @override
  String get setGoalsToMeasureProgress =>
      'Establece objetivos para medir tu progreso.';

  @override
  String goalProgress(String current, String target, String unit) {
    return '$current / $target $unit';
  }

  @override
  String get noSessionsYet => 'Sin sesiones aún';

  @override
  String get completeWorkoutToSeeHistory =>
      'Completa un entrenamiento para ver tu historial.';

  @override
  String sessionSummary(int minutes, int calories) {
    return '$minutes min · $calories kcal';
  }

  @override
  String get savedSuccessfully => 'Guardado';

  @override
  String get routinesSubtitle => 'Encuentra un entrenamiento para tu día';

  @override
  String get searchWorkouts => 'Buscar entrenamientos';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get clearFilters => 'Quitar filtros';

  @override
  String get filterByCategory => 'Categoría';

  @override
  String get filterByLevel => 'Nivel';

  @override
  String get anyLevel => 'Cualquier nivel';

  @override
  String workoutsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrenamientos',
      one: '1 entrenamiento',
    );
    return '$_temp0';
  }

  @override
  String get noSearchResults => 'Ningún entrenamiento coincide con tu búsqueda';

  @override
  String get noSearchResultsHint =>
      'Prueba con otra palabra o quita los filtros.';

  @override
  String get difficultyBeginner => 'Principiante';

  @override
  String get difficultyIntermediate => 'Intermedio';

  @override
  String get difficultyAdvanced => 'Avanzado';

  @override
  String get categoryCardio => 'Cardio';

  @override
  String get categoryStrength => 'Fuerza';

  @override
  String get categoryFlexibility => 'Flexibilidad';

  @override
  String get categoryFullBody => 'Cuerpo completo';

  @override
  String get categoryCore => 'Abdomen';

  @override
  String get noEquipment => 'Sin equipo';

  @override
  String get seeAll => 'Ver todo';

  @override
  String get todaySection => 'Hoy';

  @override
  String get progressSubtitle => 'Tu historial, peso y metas';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get workoutsThisWeek => 'Sesiones esta semana';

  @override
  String get goalsCompleted => 'Metas cumplidas';

  @override
  String goalsCompletedOf(int done, int total) {
    return '$done de $total';
  }

  @override
  String weekDayActive(String day) {
    return '$day: entrenamiento hecho';
  }

  @override
  String weekDayInactive(String day) {
    return '$day: sin entrenamiento';
  }

  @override
  String weekSummary(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions entrenamientos · $minutes min activos',
      one: '1 entrenamiento · $minutes min activos',
      zero: 'Aún no entrenas esta semana. Hoy es un buen día para empezar.',
    );
    return '$_temp0';
  }

  @override
  String get totalSessions => 'Sesiones totales';

  @override
  String get openSourceLicenses => 'Licencias de código abierto';

  @override
  String get appVersion => 'Versión de la app';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

  @override
  String languageSystemResolved(String language) {
    return 'Idioma del dispositivo ($language)';
  }

  @override
  String get openProfile => 'Abrir perfil';

  @override
  String get checkingSession => 'Verificando tu sesión';

  @override
  String versionPill(String version) {
    return 'v$version';
  }

  @override
  String appVersionValue(String version) {
    return 'Versión de la app $version';
  }

  @override
  String waterGoalProgress(String percent) {
    return '$percent de la meta diaria';
  }
}
