// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FitMotiv'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Your Fitness Journey'**
  String get appTagline;

  /// No description provided for @devEnvironment.
  ///
  /// In en, this message translates to:
  /// **'DEV environment'**
  String get devEnvironment;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Please try again.'**
  String get errorTimeout;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Please try again later.'**
  String get errorServer;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'The app is not configured: API_URL is missing in this build.'**
  String get errorNotConfigured;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @sessionCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t verify your session.'**
  String get sessionCheckFailed;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @usernameOptional.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get usernameOptional;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your training.'**
  String get loginSubtitle;

  /// No description provided for @createYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Your Account'**
  String get createYourAccount;

  /// No description provided for @joinFitMotivSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join FitMotiv and start your fitness journey today'**
  String get joinFitMotivSubtitle;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @passwordRules.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, including an uppercase letter, a lowercase letter and a number.'**
  String get passwordRules;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @accountCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Account created. You can sign in now.'**
  String get accountCreatedMessage;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Do you want to log out?'**
  String get logoutConfirm;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @routines.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get routines;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}!'**
  String greeting(String name);

  /// No description provided for @quoteOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Quote of the Day'**
  String get quoteOfTheDay;

  /// No description provided for @workoutOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Workout of the Day'**
  String get workoutOfTheDay;

  /// No description provided for @noWorkoutOfDay.
  ///
  /// In en, this message translates to:
  /// **'No workout of the day yet'**
  String get noWorkoutOfDay;

  /// No description provided for @yourProgress.
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get yourProgress;

  /// No description provided for @latestWeight.
  ///
  /// In en, this message translates to:
  /// **'Latest weight'**
  String get latestWeight;

  /// No description provided for @workoutsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get workoutsCompleted;

  /// No description provided for @activeGoals.
  ///
  /// In en, this message translates to:
  /// **'Active goals'**
  String get activeGoals;

  /// No description provided for @viewWorkout.
  ///
  /// In en, this message translates to:
  /// **'View workout'**
  String get viewWorkout;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesShort(int count);

  /// No description provided for @waterTracker.
  ///
  /// In en, this message translates to:
  /// **'Water Tracker'**
  String get waterTracker;

  /// No description provided for @waterCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {target} glasses'**
  String waterCount(int count, int target);

  /// No description provided for @waterReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached! Stay hydrated.'**
  String get waterReached;

  /// No description provided for @addGlass.
  ///
  /// In en, this message translates to:
  /// **'Add a glass'**
  String get addGlass;

  /// No description provided for @removeGlass.
  ///
  /// In en, this message translates to:
  /// **'Remove a glass'**
  String get removeGlass;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @noRoutinesYet.
  ///
  /// In en, this message translates to:
  /// **'No routines yet'**
  String get noRoutinesYet;

  /// No description provided for @noWorkoutsInCategory.
  ///
  /// In en, this message translates to:
  /// **'No workouts in this category'**
  String get noWorkoutsInCategory;

  /// No description provided for @exercisesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises'**
  String exercisesCount(int count);

  /// No description provided for @startWorkout.
  ///
  /// In en, this message translates to:
  /// **'Start Workout'**
  String get startWorkout;

  /// No description provided for @noExercises.
  ///
  /// In en, this message translates to:
  /// **'This workout has no exercises yet.'**
  String get noExercises;

  /// No description provided for @repsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reps'**
  String repsCount(int count);

  /// No description provided for @secondsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String secondsCount(int count);

  /// No description provided for @rest.
  ///
  /// In en, this message translates to:
  /// **'REST'**
  String get rest;

  /// No description provided for @nextExercise.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String nextExercise(String name);

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @skipRest.
  ///
  /// In en, this message translates to:
  /// **'Skip rest'**
  String get skipRest;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @quitWorkout.
  ///
  /// In en, this message translates to:
  /// **'Quit Workout?'**
  String get quitWorkout;

  /// No description provided for @quitWorkoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Your progress for this session will be lost.'**
  String get quitWorkoutConfirm;

  /// No description provided for @quit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get quit;

  /// No description provided for @workoutCompletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Workout completed successfully!'**
  String get workoutCompletedMsg;

  /// No description provided for @savingSession.
  ///
  /// In en, this message translates to:
  /// **'Saving session...'**
  String get savingSession;

  /// No description provided for @sessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Session saved to your progress.'**
  String get sessionSaved;

  /// No description provided for @sessionSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The session could not be saved.'**
  String get sessionSaveFailed;

  /// No description provided for @estimatedCalories.
  ///
  /// In en, this message translates to:
  /// **'~{count} kcal (estimated)'**
  String estimatedCalories(int count);

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessions;

  /// No description provided for @registerWeight.
  ///
  /// In en, this message translates to:
  /// **'Register Weight'**
  String get registerWeight;

  /// No description provided for @weightHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 160.5'**
  String get weightHint;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptional;

  /// No description provided for @invalidPositiveNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number greater than 0'**
  String get invalidPositiveNumber;

  /// No description provided for @noWeightRecords.
  ///
  /// In en, this message translates to:
  /// **'No weight records'**
  String get noWeightRecords;

  /// No description provided for @startMonitoringWeight.
  ///
  /// In en, this message translates to:
  /// **'Start monitoring your weight to see progress.'**
  String get startMonitoringWeight;

  /// No description provided for @weightUnit.
  ///
  /// In en, this message translates to:
  /// **'lbs'**
  String get weightUnit;

  /// No description provided for @weightWithUnit.
  ///
  /// In en, this message translates to:
  /// **'{weight} lbs'**
  String weightWithUnit(String weight);

  /// No description provided for @weightChangeLabel.
  ///
  /// In en, this message translates to:
  /// **'{change} lbs since previous entry'**
  String weightChangeLabel(String change);

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New Goal'**
  String get newGoal;

  /// No description provided for @goalTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get goalTitle;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// No description provided for @targetValue.
  ///
  /// In en, this message translates to:
  /// **'Target value'**
  String get targetValue;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @noGoals.
  ///
  /// In en, this message translates to:
  /// **'No goals'**
  String get noGoals;

  /// No description provided for @setGoalsToMeasureProgress.
  ///
  /// In en, this message translates to:
  /// **'Set goals to measure your progress.'**
  String get setGoalsToMeasureProgress;

  /// No description provided for @goalProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {target} {unit}'**
  String goalProgress(String current, String target, String unit);

  /// No description provided for @noSessionsYet.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet'**
  String get noSessionsYet;

  /// No description provided for @completeWorkoutToSeeHistory.
  ///
  /// In en, this message translates to:
  /// **'Complete a workout to see your history.'**
  String get completeWorkoutToSeeHistory;

  /// No description provided for @sessionSummary.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min · {calories} kcal'**
  String sessionSummary(int minutes, int calories);

  /// No description provided for @savedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedSuccessfully;

  /// No description provided for @routinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find a workout that fits your day'**
  String get routinesSubtitle;

  /// No description provided for @searchWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Search workouts'**
  String get searchWorkouts;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @filterByCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterByCategory;

  /// No description provided for @filterByLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get filterByLevel;

  /// No description provided for @anyLevel.
  ///
  /// In en, this message translates to:
  /// **'Any level'**
  String get anyLevel;

  /// No description provided for @workoutsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 workout} other{{count} workouts}}'**
  String workoutsFound(int count);

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No workouts match your search'**
  String get noSearchResults;

  /// No description provided for @noSearchResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try another word or clear the filters.'**
  String get noSearchResultsHint;

  /// No description provided for @difficultyBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get difficultyBeginner;

  /// No description provided for @difficultyIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get difficultyIntermediate;

  /// No description provided for @difficultyAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get difficultyAdvanced;

  /// No description provided for @categoryCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get categoryCardio;

  /// No description provided for @categoryStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get categoryStrength;

  /// No description provided for @categoryFlexibility.
  ///
  /// In en, this message translates to:
  /// **'Flexibility'**
  String get categoryFlexibility;

  /// No description provided for @categoryFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get categoryFullBody;

  /// No description provided for @categoryCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get categoryCore;

  /// No description provided for @noEquipment.
  ///
  /// In en, this message translates to:
  /// **'No equipment'**
  String get noEquipment;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @todaySection.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todaySection;

  /// No description provided for @progressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your history, weight and goals'**
  String get progressSubtitle;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// No description provided for @workoutsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Workouts this week'**
  String get workoutsThisWeek;

  /// No description provided for @goalsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Goals completed'**
  String get goalsCompleted;

  /// No description provided for @goalsCompletedOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String goalsCompletedOf(int done, int total);

  /// No description provided for @weekDayActive.
  ///
  /// In en, this message translates to:
  /// **'{day}: workout done'**
  String weekDayActive(String day);

  /// No description provided for @weekDayInactive.
  ///
  /// In en, this message translates to:
  /// **'{day}: no workout'**
  String weekDayInactive(String day);

  /// No description provided for @weekSummary.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =0{No workouts yet this week. Today is a good day to start.} =1{1 workout · {minutes} active min} other{{sessions} workouts · {minutes} active min}}'**
  String weekSummary(int sessions, int minutes);

  /// Progress stat: number of logged workout sessions
  ///
  /// In en, this message translates to:
  /// **'Total sessions'**
  String get totalSessions;

  /// Profile: opens the licenses page (packages and bundled fonts)
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get openSourceLicenses;

  /// Profile: label above the installed version, e.g. 1.0.0+1
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// Profile: heading of the app language setting
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Language option that follows the device language
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// Explains System mode; language is the resolved language name in its own language, e.g. Español
  ///
  /// In en, this message translates to:
  /// **'Device language ({language})'**
  String languageSystemResolved(String language);

  /// Screen reader label of the avatar button in screen headers.
  ///
  /// In en, this message translates to:
  /// **'Open profile'**
  String get openProfile;

  /// Splash status while the stored session is validated.
  ///
  /// In en, this message translates to:
  /// **'Checking your session'**
  String get checkingSession;

  /// Splash version pill, e.g. v1.0.0+1.
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String versionPill(String version);

  /// Screen reader label of the splash version pill.
  ///
  /// In en, this message translates to:
  /// **'App version {version}'**
  String appVersionValue(String version);

  /// Hydration status: share of the daily goal, e.g. 38% or 125% (already formatted for the locale).
  ///
  /// In en, this message translates to:
  /// **'{percent} of daily goal'**
  String waterGoalProgress(String percent);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
