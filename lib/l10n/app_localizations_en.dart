// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FitMotiv';

  @override
  String get appTagline => 'Your Fitness Journey';

  @override
  String get devEnvironment => 'DEV environment';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get errorNetwork =>
      'Could not reach the server. Check your connection and try again.';

  @override
  String get errorTimeout =>
      'The server took too long to respond. Please try again.';

  @override
  String get errorServer => 'The server had a problem. Please try again later.';

  @override
  String get errorUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorInvalidCredentials => 'Invalid email or password.';

  @override
  String get errorNotConfigured =>
      'The app is not configured: API_URL is missing in this build.';

  @override
  String get errorRateLimited =>
      'Too many requests. Please wait a moment and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get sessionCheckFailed => 'We couldn\'t verify your session.';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get fullName => 'Full Name';

  @override
  String get usernameOptional => 'Username (optional)';

  @override
  String get username => 'Username';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to continue your training.';

  @override
  String get createYourAccount => 'Create Your Account';

  @override
  String get joinFitMotivSubtitle =>
      'Join FitMotiv and start your fitness journey today';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get invalidEmail => 'Enter a valid email address';

  @override
  String get passwordRules =>
      'At least 8 characters, including an uppercase letter, a lowercase letter and a number.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get accountCreatedMessage => 'Account created. You can sign in now.';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Do you want to log out?';

  @override
  String get home => 'Home';

  @override
  String get routines => 'Routines';

  @override
  String get progress => 'Progress';

  @override
  String get profile => 'Profile';

  @override
  String greeting(String name) {
    return 'Hello, $name!';
  }

  @override
  String get quoteOfTheDay => 'Quote of the Day';

  @override
  String get workoutOfTheDay => 'Workout of the Day';

  @override
  String get noWorkoutOfDay => 'No workout of the day yet';

  @override
  String get yourProgress => 'Your progress';

  @override
  String get latestWeight => 'Latest weight';

  @override
  String get workoutsCompleted => 'Workouts';

  @override
  String get activeGoals => 'Active goals';

  @override
  String get viewWorkout => 'View workout';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String get waterTracker => 'Water Tracker';

  @override
  String waterCount(int count, int target) {
    return '$count of $target glasses';
  }

  @override
  String get waterReached => 'Goal reached! Stay hydrated.';

  @override
  String get addGlass => 'Add a glass';

  @override
  String get removeGlass => 'Remove a glass';

  @override
  String get all => 'All';

  @override
  String get noRoutinesYet => 'No routines yet';

  @override
  String get noWorkoutsInCategory => 'No workouts in this category';

  @override
  String exercisesCount(int count) {
    return '$count exercises';
  }

  @override
  String get startWorkout => 'Start Workout';

  @override
  String get noExercises => 'This workout has no exercises yet.';

  @override
  String repsCount(int count) {
    return '$count reps';
  }

  @override
  String secondsCount(int count) {
    return '$count s';
  }

  @override
  String get rest => 'REST';

  @override
  String nextExercise(String name) {
    return 'Next: $name';
  }

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get done => 'Done';

  @override
  String get skipRest => 'Skip rest';

  @override
  String get previous => 'Previous';

  @override
  String get quitWorkout => 'Quit Workout?';

  @override
  String get quitWorkoutConfirm =>
      'Your progress for this session will be lost.';

  @override
  String get quit => 'Quit';

  @override
  String get workoutCompletedMsg => 'Workout completed successfully!';

  @override
  String get savingSession => 'Saving session...';

  @override
  String get sessionSaved => 'Session saved to your progress.';

  @override
  String get sessionSaveFailed => 'The session could not be saved.';

  @override
  String estimatedCalories(int count) {
    return '~$count kcal (estimated)';
  }

  @override
  String get finish => 'Finish';

  @override
  String get weight => 'Weight';

  @override
  String get goals => 'Goals';

  @override
  String get sessions => 'Sessions';

  @override
  String get registerWeight => 'Register Weight';

  @override
  String get weightHint => 'e.g. 160.5';

  @override
  String get notesOptional => 'Notes (optional)';

  @override
  String get invalidPositiveNumber => 'Enter a number greater than 0';

  @override
  String get noWeightRecords => 'No weight records';

  @override
  String get startMonitoringWeight =>
      'Start monitoring your weight to see progress.';

  @override
  String get weightUnit => 'lbs';

  @override
  String weightWithUnit(String weight) {
    return '$weight lbs';
  }

  @override
  String weightChangeLabel(String change) {
    return '$change lbs since previous entry';
  }

  @override
  String get newGoal => 'New Goal';

  @override
  String get goalTitle => 'Title';

  @override
  String get descriptionOptional => 'Description (optional)';

  @override
  String get targetValue => 'Target value';

  @override
  String get unit => 'Unit';

  @override
  String get noGoals => 'No goals';

  @override
  String get setGoalsToMeasureProgress => 'Set goals to measure your progress.';

  @override
  String goalProgress(String current, String target, String unit) {
    return '$current / $target $unit';
  }

  @override
  String get noSessionsYet => 'No sessions yet';

  @override
  String get completeWorkoutToSeeHistory =>
      'Complete a workout to see your history.';

  @override
  String sessionSummary(int minutes, int calories) {
    return '$minutes min · $calories kcal';
  }

  @override
  String get savedSuccessfully => 'Saved';

  @override
  String get routinesSubtitle => 'Find a workout that fits your day';

  @override
  String get searchWorkouts => 'Search workouts';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get filterByCategory => 'Category';

  @override
  String get filterByLevel => 'Level';

  @override
  String get anyLevel => 'Any level';

  @override
  String workoutsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '1 workout',
    );
    return '$_temp0';
  }

  @override
  String get noSearchResults => 'No workouts match your search';

  @override
  String get noSearchResultsHint => 'Try another word or clear the filters.';

  @override
  String get difficultyBeginner => 'Beginner';

  @override
  String get difficultyIntermediate => 'Intermediate';

  @override
  String get difficultyAdvanced => 'Advanced';

  @override
  String get categoryCardio => 'Cardio';

  @override
  String get categoryStrength => 'Strength';

  @override
  String get categoryFlexibility => 'Flexibility';

  @override
  String get categoryFullBody => 'Full body';

  @override
  String get categoryCore => 'Core';

  @override
  String get noEquipment => 'No equipment';

  @override
  String get seeAll => 'See all';

  @override
  String get todaySection => 'Today';

  @override
  String get progressSubtitle => 'Your history, weight and goals';

  @override
  String get thisWeek => 'This week';

  @override
  String get workoutsThisWeek => 'Workouts this week';

  @override
  String get goalsCompleted => 'Goals completed';

  @override
  String goalsCompletedOf(int done, int total) {
    return '$done of $total';
  }

  @override
  String weekDayActive(String day) {
    return '$day: workout done';
  }

  @override
  String weekDayInactive(String day) {
    return '$day: no workout';
  }

  @override
  String weekSummary(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions workouts · $minutes active min',
      one: '1 workout · $minutes active min',
      zero: 'No workouts yet this week. Today is a good day to start.',
    );
    return '$_temp0';
  }

  @override
  String get totalSessions => 'Total sessions';

  @override
  String get openSourceLicenses => 'Open-source licenses';

  @override
  String get appVersion => 'App version';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String languageSystemResolved(String language) {
    return 'Device language ($language)';
  }

  @override
  String get openProfile => 'Open profile';

  @override
  String get checkingSession => 'Checking your session';

  @override
  String versionPill(String version) {
    return 'v$version';
  }

  @override
  String appVersionValue(String version) {
    return 'App version $version';
  }

  @override
  String waterGoalProgress(String percent) {
    return '$percent of daily goal';
  }
}
