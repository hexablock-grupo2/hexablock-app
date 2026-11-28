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
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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

  /// Name of the suite, shown on the home screen and as the app title. Not translated.
  ///
  /// In en, this message translates to:
  /// **'HexaBlock Suite'**
  String get appTitle;

  /// Tooltip and accessibility label of the settings button on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// One-line hint under the Hexa Lines card on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Place pieces and complete lines on 3 axes'**
  String get variantHintLines;

  /// One-line hint under the Hexa Fit card on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Fit every piece into the closed shape'**
  String get variantHintFit;

  /// One-line hint under the Hexa Sort card on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Stack chips and merge same-colour stacks'**
  String get variantHintSort;

  /// One-line hint under the Hexa Merge card on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Slide in 6 directions and merge equal numbers'**
  String get variantHintMerge;

  /// Shown on the home screen when the list of games fails to load.
  ///
  /// In en, this message translates to:
  /// **'The games could not be loaded.'**
  String get homeLoadError;

  /// Button that tries to load the list of games again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get homeRetry;

  /// Short message for a feature that is not available yet.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// Title of the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Section header for the language choice, uppercase like the mockup HUD labels.
  ///
  /// In en, this message translates to:
  /// **'LANGUAGE'**
  String get settingsLanguageSection;

  /// Language option that follows the device language.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsLanguageSystem;

  /// Name of the Spanish language, always written in Spanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// Name of the English language, always written in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Section header for the audio switches.
  ///
  /// In en, this message translates to:
  /// **'SOUND'**
  String get settingsAudioSection;

  /// Switch that mutes the sound effects.
  ///
  /// In en, this message translates to:
  /// **'Mute sound effects'**
  String get settingsMuteSound;

  /// Switch that mutes the background music.
  ///
  /// In en, this message translates to:
  /// **'Mute music'**
  String get settingsMuteMusic;

  /// Progress line of the level selection: completed levels and stars earned.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} COMPLETED · ★ {stars}/{maxStars}'**
  String levelSelectProgress(int completed, int total, int stars, int maxStars);

  /// Accessibility label of a locked level tile.
  ///
  /// In en, this message translates to:
  /// **'Level {number} locked'**
  String levelLockedLabel(int number);

  /// Shown when the level list fails to load.
  ///
  /// In en, this message translates to:
  /// **'The levels could not be loaded.'**
  String get levelLoadError;

  /// HUD label of the current score.
  ///
  /// In en, this message translates to:
  /// **'POINTS'**
  String get hudScore;

  /// HUD label of the best score.
  ///
  /// In en, this message translates to:
  /// **'BEST'**
  String get hudBest;

  /// HUD label of the level number.
  ///
  /// In en, this message translates to:
  /// **'LEVEL'**
  String get hudLevel;

  /// HUD label of placed pieces out of the total.
  ///
  /// In en, this message translates to:
  /// **'PIECES'**
  String get hudPieces;

  /// HUD label of goals reached out of the level target.
  ///
  /// In en, this message translates to:
  /// **'GOAL'**
  String get hudGoals;

  /// HUD label of moves made out of the allowed moves.
  ///
  /// In en, this message translates to:
  /// **'MOVES'**
  String get hudMoves;

  /// Title of the tray that offers pieces to place.
  ///
  /// In en, this message translates to:
  /// **'PIECES'**
  String get gameTrayPieces;

  /// Title of the tray that shows the next stack (Hexa Sort style).
  ///
  /// In en, this message translates to:
  /// **'NEXT STACK'**
  String get gameTrayNextStack;

  /// Title of the tray that shows the tiles that may appear (Hexa Merge style).
  ///
  /// In en, this message translates to:
  /// **'NEW RANDOM TILE'**
  String get gameTrayNextTiles;

  /// Yellow message above the board after scoring.
  ///
  /// In en, this message translates to:
  /// **'+{points} POINTS'**
  String gameMessagePoints(int points);

  /// Yellow message above the board when a goal is reached.
  ///
  /// In en, this message translates to:
  /// **'STACK COMPLETE · +1 GOAL'**
  String get gameMessageGoal;

  /// Button that undoes the last move.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get gameUndo;

  /// Button that redoes the last undone move.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get gameRedo;

  /// Tooltip of the pause button on the game screen.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get gamePause;

  /// Title of the pause menu.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get pauseTitle;

  /// Pause menu button that resumes the game.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get pauseResume;

  /// Pause menu button that restarts the game from the beginning.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get pauseRestart;

  /// Pause menu button that leaves the game.
  ///
  /// In en, this message translates to:
  /// **'Exit to menu'**
  String get pauseExit;

  /// Headline of the result screen after winning.
  ///
  /// In en, this message translates to:
  /// **'VICTORY!'**
  String get resultVictory;

  /// Headline of the result screen after losing.
  ///
  /// In en, this message translates to:
  /// **'GAME OVER'**
  String get resultDefeat;

  /// Result screen button that opens the next level.
  ///
  /// In en, this message translates to:
  /// **'Next level'**
  String get resultNextLevel;

  /// Result screen button that starts a new game of the same variant.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get resultNewGame;

  /// Result screen button that plays the same game or level again after a defeat.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get resultRetry;

  /// Result screen button that goes back to the home screen.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get resultHome;

  /// Title of the sign-in and registration screen.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get authTitle;

  /// Mode selector option for signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authLogin;

  /// Mode selector option for creating an account.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get authRegister;

  /// Label of the email field.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// Label of the username field (registration only).
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// Label of the password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// Button that sends the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSubmitLogin;

  /// Button that sends the registration form.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authSubmitRegister;

  /// Validation error for an empty required field.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get errorRequired;

  /// Validation error for a malformed email.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get errorInvalidEmail;

  /// Validation error for a username that is too short or too long.
  ///
  /// In en, this message translates to:
  /// **'Use {min} to {max} characters'**
  String errorUsernameLength(int min, int max);

  /// Validation error for a username with forbidden characters.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers and _'**
  String get errorUsernameCharacters;

  /// Validation error for a password that is too short.
  ///
  /// In en, this message translates to:
  /// **'At least {min} characters'**
  String errorPasswordTooShort(int min);

  /// Shown when the server rejects the sign-in.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get authInvalidCredentials;

  /// Shown when registering an email that already has an account.
  ///
  /// In en, this message translates to:
  /// **'That email is already registered.'**
  String get authEmailTaken;

  /// Shown when the server cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again.'**
  String get authNetwork;

  /// Message shown after signing in or registering.
  ///
  /// In en, this message translates to:
  /// **'Hi, {username}!'**
  String authWelcome(String username);

  /// Title of the leaderboard screen.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTitle;

  /// Leaderboard filter option that shows the whole game, not a single level.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get leaderboardOverall;

  /// Leaderboard filter option for one level.
  ///
  /// In en, this message translates to:
  /// **'Level {number}'**
  String leaderboardLevel(int number);

  /// Shown when the leaderboard fails to load.
  ///
  /// In en, this message translates to:
  /// **'The leaderboard could not be loaded.'**
  String get leaderboardLoadError;

  /// Shown when the selected leaderboard has no entries.
  ///
  /// In en, this message translates to:
  /// **'No scores yet.'**
  String get leaderboardEmpty;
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
