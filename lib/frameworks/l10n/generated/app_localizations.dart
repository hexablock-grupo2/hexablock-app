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

  /// Short subtitle shown on the welcome screen.
  ///
  /// In en, this message translates to:
  /// **'Four hexagonal puzzle games, one unified board.'**
  String get welcomeSubtitle;

  /// Primary button on the welcome screen that opens the variant menu.
  ///
  /// In en, this message translates to:
  /// **'Start playing'**
  String get welcomeStart;

  /// Button that tries a failed load again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Dialog button that closes the dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Accessibility label of a loading indicator.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// Tooltip and accessibility label of the settings button on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// Tooltip and accessibility label of the leaderboard button on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get homeLeaderboardTooltip;

  /// Tooltip and accessibility label of the account button on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get homeAccountTooltip;

  /// Shown on the home screen when the app offers no game.
  ///
  /// In en, this message translates to:
  /// **'No games available.'**
  String get homeEmpty;

  /// Card button that starts a game, or opens the level selection.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get homePlay;

  /// Card button that continues the saved game.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get homeContinue;

  /// Card button that starts a new game when a saved game exists.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get homeNewGame;

  /// Card button that starts a new game because the saved game cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Start new'**
  String get homeStartNew;

  /// Note on a card whose saved game is damaged.
  ///
  /// In en, this message translates to:
  /// **'The saved game could not be read.'**
  String get homeSavedUnreadable;

  /// Accessibility label of the bar shown while the progress is synchronised.
  ///
  /// In en, this message translates to:
  /// **'Syncing progress'**
  String get homeSyncing;

  /// Title of the confirmation shown before a new game replaces the saved one.
  ///
  /// In en, this message translates to:
  /// **'Replace the saved game?'**
  String get replaceSavedTitle;

  /// Body of the confirmation shown before a new game replaces the saved one.
  ///
  /// In en, this message translates to:
  /// **'Starting a new game deletes the game you saved.'**
  String get replaceSavedBody;

  /// Button that confirms replacing the saved game.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replaceSavedConfirm;

  /// Name of the Hexa Lines game. Not translated.
  ///
  /// In en, this message translates to:
  /// **'HEXA LINES'**
  String get variantHexaLinesTitle;

  /// One-line hint of the Hexa Lines game.
  ///
  /// In en, this message translates to:
  /// **'Place pieces and complete lines on 3 axes'**
  String get variantHexaLinesHint;

  /// Name of the Hexa Fit game. Not translated.
  ///
  /// In en, this message translates to:
  /// **'HEXA FIT'**
  String get variantHexaFitTitle;

  /// One-line hint of the Hexa Fit game.
  ///
  /// In en, this message translates to:
  /// **'Fit every piece into the closed shape'**
  String get variantHexaFitHint;

  /// Name of the Hexa Sort game. Not translated.
  ///
  /// In en, this message translates to:
  /// **'HEXA SORT'**
  String get variantHexaSortTitle;

  /// One-line hint of the Hexa Sort game.
  ///
  /// In en, this message translates to:
  /// **'Stack chips and merge same-colour stacks'**
  String get variantHexaSortHint;

  /// Name of the Hexa Merge game. Not translated.
  ///
  /// In en, this message translates to:
  /// **'HEXA MERGE'**
  String get variantHexaMergeTitle;

  /// One-line hint of the Hexa Merge game.
  ///
  /// In en, this message translates to:
  /// **'Slide in 6 directions and merge equal numbers'**
  String get variantHexaMergeHint;

  /// Progress line of the level selection: completed levels and stars earned.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} COMPLETED · ★ {stars}/{maxStars}'**
  String levelSelectProgress(int completed, int total, int stars, int maxStars);

  /// Progress line of the level selection for a game that gives no stars.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} COMPLETED'**
  String levelSelectProgressNoStars(int completed, int total);

  /// Accessibility label of an open level tile that has no stars.
  ///
  /// In en, this message translates to:
  /// **'Level {number}'**
  String levelTileLabel(int number);

  /// Accessibility label of an open level tile with the stars won.
  ///
  /// In en, this message translates to:
  /// **'Level {number}, {stars, plural, =0{no stars} =1{1 star} other{{stars} stars}}'**
  String levelTileLabelStars(int number, int stars);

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

  /// Shown when the game has no levels to list.
  ///
  /// In en, this message translates to:
  /// **'There are no levels yet.'**
  String get levelSelectEmpty;

  /// HUD label of the current score.
  ///
  /// In en, this message translates to:
  /// **'POINTS'**
  String get statScore;

  /// HUD label of the moves made.
  ///
  /// In en, this message translates to:
  /// **'MOVES'**
  String get statMoves;

  /// HUD label of the time played.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get statTime;

  /// HUD label of placed pieces out of the total.
  ///
  /// In en, this message translates to:
  /// **'PIECES'**
  String get statPieces;

  /// HUD label of goals reached out of the level target.
  ///
  /// In en, this message translates to:
  /// **'GOALS'**
  String get statGoals;

  /// HUD label of the turns in a row that cleared a line.
  ///
  /// In en, this message translates to:
  /// **'STREAK'**
  String get statStreak;

  /// Title of the tray that offers pieces to place.
  ///
  /// In en, this message translates to:
  /// **'PIECES'**
  String get trayPieces;

  /// Title of the tray that shows the next stack.
  ///
  /// In en, this message translates to:
  /// **'NEXT STACK'**
  String get trayNextStack;

  /// Yellow message above the board after scoring.
  ///
  /// In en, this message translates to:
  /// **'+{points} POINTS'**
  String messagePointsGained(int points);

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

  /// Tooltip and accessibility label of the button that turns a tray piece clockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate clockwise'**
  String get gameRotateClockwise;

  /// Tooltip and accessibility label of the button that turns a tray piece counterclockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate counterclockwise'**
  String get gameRotateCounterclockwise;

  /// Accessibility label of a piece in the tray.
  ///
  /// In en, this message translates to:
  /// **'Piece {number}'**
  String gameTrayPieceLabel(int number);

  /// Accessibility label of the board.
  ///
  /// In en, this message translates to:
  /// **'Game board'**
  String get gameBoardLabel;

  /// Shown when the game screen cannot start or continue a game.
  ///
  /// In en, this message translates to:
  /// **'The game could not be loaded.'**
  String get gameLoadError;

  /// Message shown when the game refuses a move.
  ///
  /// In en, this message translates to:
  /// **'That move is not allowed.'**
  String get gameMoveRejected;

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

  /// Accessibility label of the stars won in a level.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, =0{No stars} =1{1 star} other{{stars} stars}}'**
  String resultStarsLabel(int stars);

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
  String get languageEs;

  /// Name of the English language, always written in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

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

  /// Label of the slider that sets the volume of the sound effects.
  ///
  /// In en, this message translates to:
  /// **'Game sounds volume'**
  String get settingsSoundVolume;

  /// Label of the slider that sets the volume of the background music.
  ///
  /// In en, this message translates to:
  /// **'Music volume'**
  String get settingsMusicVolume;

  /// Label of the choice of background music track.
  ///
  /// In en, this message translates to:
  /// **'Background music'**
  String get settingsMusicTrack;

  /// Name of the guitar background music track.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get musicTrackGuitar;

  /// Name of the ukulele background music track.
  ///
  /// In en, this message translates to:
  /// **'Ukulele'**
  String get musicTrackUkulele;

  /// Name of the piano background music track.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get musicTrackPiano;

  /// Section header for the theme choice, uppercase like the mockup HUD labels.
  ///
  /// In en, this message translates to:
  /// **'THEME'**
  String get settingsThemeSection;

  /// Name of a theme of the screens, by its id.
  ///
  /// In en, this message translates to:
  /// **'{theme, select, default{Dark Mode} light{Light Mode} paper{Paper} neon{Neon} candy{Candy} pixel{Pixel} other{{theme}}}'**
  String themeName(String theme);

  /// Alert message shown when the player unlocks one or more new themes.
  ///
  /// In en, this message translates to:
  /// **'Theme unlocked: {theme}! You can now choose it in Settings.'**
  String themeUnlockedAlert(String theme);

  /// Unlock progress shown on a locked theme unlocked by completing levels.
  ///
  /// In en, this message translates to:
  /// **'{game}: {current}/{target} levels'**
  String themeUnlockLevels(String game, int current, int target);

  /// Unlock progress shown on a locked theme unlocked by reaching a high score.
  ///
  /// In en, this message translates to:
  /// **'{game}: {current}/{target} pts'**
  String themeUnlockScore(String game, int current, int target);

  /// Accessibility label of a theme that has not been unlocked yet.
  ///
  /// In en, this message translates to:
  /// **'{theme} (locked)'**
  String themeLockedTooltip(String theme);

  /// Section header of the buttons that delete the progress of each game on this device.
  ///
  /// In en, this message translates to:
  /// **'Reset progress on this device'**
  String get settingsResetProgress;

  /// Note under the reset section: the account keeps its progress.
  ///
  /// In en, this message translates to:
  /// **'If you are logged in, the next sync brings your account\'s progress back.'**
  String get settingsResetNote;

  /// Button that resets the progress of one game.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsResetButton;

  /// Accessibility label of the reset button of one game.
  ///
  /// In en, this message translates to:
  /// **'Reset progress of {game}'**
  String settingsResetGameLabel(String game);

  /// Title of the confirmation before resetting the progress of one game.
  ///
  /// In en, this message translates to:
  /// **'Reset {game}?'**
  String settingsResetConfirmTitle(String game);

  /// Body of the confirmation before resetting the progress of one game.
  ///
  /// In en, this message translates to:
  /// **'This deletes your progress in {game} on this device. If you are logged in, the next sync brings your account\'s progress back.'**
  String settingsResetConfirmBody(String game);

  /// Message shown after the progress of a game was reset.
  ///
  /// In en, this message translates to:
  /// **'Progress reset.'**
  String get settingsResetDone;

  /// Note shown in the settings of a build that has no server.
  ///
  /// In en, this message translates to:
  /// **'This is an offline build: your progress stays on this device.'**
  String get settingsOfflineNote;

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

  /// Message shown after signing in or registering, and on the account screen while an account is signed in.
  ///
  /// In en, this message translates to:
  /// **'You are signed in.'**
  String get authSignedIn;

  /// Button that signs the account out of this device.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authLogout;

  /// Note under the log out button.
  ///
  /// In en, this message translates to:
  /// **'Logging out keeps your progress on this device.'**
  String get authLogoutNote;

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

  /// Shown when registering a username that already exists.
  ///
  /// In en, this message translates to:
  /// **'That username is already taken.'**
  String get authUsernameTaken;

  /// Shown when the server rejects the form data.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept these data. Check the fields.'**
  String get authInvalidData;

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
  /// **'Only letters, numbers, _ and -'**
  String get errorUsernameCharacters;

  /// Validation error for a password that is too short or too long. The server counts bytes.
  ///
  /// In en, this message translates to:
  /// **'Use {min} to {max} bytes (accented letters count as 2)'**
  String errorPasswordLength(int min, int max);

  /// Shown when the server cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again.'**
  String get errorNetwork;

  /// Shown when an action needs a server and the build has none.
  ///
  /// In en, this message translates to:
  /// **'This build has no server.'**
  String get errorOffline;

  /// Shown when the server no longer accepts the saved session.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get errorSessionExpired;

  /// Shown when the device cannot write the saved data.
  ///
  /// In en, this message translates to:
  /// **'The device could not save the data. Free some space and try again.'**
  String get errorStorage;

  /// Shown when the saved data is damaged.
  ///
  /// In en, this message translates to:
  /// **'The saved data could not be read.'**
  String get errorUnreadable;

  /// Shown when the player continues a game that is not saved.
  ///
  /// In en, this message translates to:
  /// **'There is no saved game.'**
  String get errorNoSavedGame;

  /// Shown for a failure that has no text of its own.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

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

  /// A leaderboard value counted in points.
  ///
  /// In en, this message translates to:
  /// **'{value} pts'**
  String leaderboardPoints(int value);

  /// A leaderboard value counted in stars.
  ///
  /// In en, this message translates to:
  /// **'{value} ★'**
  String leaderboardStars(int value);

  /// Shown when a piece would leave the board or cover another piece.
  ///
  /// In en, this message translates to:
  /// **'That piece does not fit there.'**
  String get rejectPieceDoesNotFit;

  /// Shown when the game has no piece with that place or id.
  ///
  /// In en, this message translates to:
  /// **'That piece is not available.'**
  String get rejectPieceUnavailable;

  /// Shown when a piece that is already placed is placed or turned again.
  ///
  /// In en, this message translates to:
  /// **'That piece is already on the board.'**
  String get rejectPieceAlreadyPlaced;

  /// Shown when the player takes off a piece that is not on the board.
  ///
  /// In en, this message translates to:
  /// **'That piece is not on the board.'**
  String get rejectPieceNotPlaced;

  /// Shown when a move aims at a cell that is not on the board.
  ///
  /// In en, this message translates to:
  /// **'That cell is outside the board.'**
  String get rejectCellOutsideBoard;

  /// Shown when a move aims at a cell that already holds something.
  ///
  /// In en, this message translates to:
  /// **'That cell is already taken.'**
  String get rejectCellNotEmpty;

  /// Shown when a slide would change nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing moves that way.'**
  String get rejectNothingMoves;

  /// Shown when undo is asked and no move was played.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to undo.'**
  String get rejectNothingToUndo;

  /// Shown when redo is asked and no move was undone.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to redo.'**
  String get rejectNothingToRedo;

  /// Shown when the player used every undo the game allows.
  ///
  /// In en, this message translates to:
  /// **'You cannot undo any more moves in this game.'**
  String get rejectNoUndosLeft;

  /// Shown when a move arrives while the game is paused.
  ///
  /// In en, this message translates to:
  /// **'The game is paused.'**
  String get rejectGamePaused;

  /// Shown when a move arrives after the game ended.
  ///
  /// In en, this message translates to:
  /// **'The game is over.'**
  String get rejectGameFinished;

  /// Screen reader value of the game board: how many cells hold something.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {total} cells filled'**
  String gameBoardSummary(int filled, int total);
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
