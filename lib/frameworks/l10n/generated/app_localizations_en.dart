// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'HexaBlock Suite';

  @override
  String get welcomeSubtitle =>
      'Four hexagonal puzzle games, one unified board.';

  @override
  String get welcomeStart => 'Start playing';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonLoading => 'Loading';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String get homeLeaderboardTooltip => 'Leaderboard';

  @override
  String get homeAccountTooltip => 'Account';

  @override
  String get homeEmpty => 'No games available.';

  @override
  String get homePlay => 'Play';

  @override
  String get homeContinue => 'Continue';

  @override
  String get homeNewGame => 'New game';

  @override
  String get homeStartNew => 'Start new';

  @override
  String get homeSavedUnreadable => 'The saved game could not be read.';

  @override
  String get homeSyncing => 'Syncing progress';

  @override
  String get replaceSavedTitle => 'Replace the saved game?';

  @override
  String get replaceSavedBody =>
      'Starting a new game deletes the game you saved.';

  @override
  String get replaceSavedConfirm => 'Replace';

  @override
  String get variantHexaLinesTitle => 'HEXA LINES';

  @override
  String get variantHexaLinesHint =>
      'Place pieces and complete lines on 3 axes';

  @override
  String get variantHexaFitTitle => 'HEXA FIT';

  @override
  String get variantHexaFitHint => 'Fit every piece into the closed shape';

  @override
  String get variantHexaSortTitle => 'HEXA SORT';

  @override
  String get variantHexaSortHint => 'Stack chips and merge same-colour stacks';

  @override
  String get variantHexaMergeTitle => 'HEXA MERGE';

  @override
  String get variantHexaMergeHint =>
      'Slide in 6 directions and merge equal numbers';

  @override
  String levelSelectProgress(
    int completed,
    int total,
    int stars,
    int maxStars,
  ) {
    return '$completed/$total COMPLETED · ★ $stars/$maxStars';
  }

  @override
  String levelSelectProgressNoStars(int completed, int total) {
    return '$completed/$total COMPLETED';
  }

  @override
  String levelTileLabel(int number) {
    return 'Level $number';
  }

  @override
  String levelTileLabelStars(int number, int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
      zero: 'no stars',
    );
    return 'Level $number, $_temp0';
  }

  @override
  String levelLockedLabel(int number) {
    return 'Level $number locked';
  }

  @override
  String get levelLoadError => 'The levels could not be loaded.';

  @override
  String get levelSelectEmpty => 'There are no levels yet.';

  @override
  String get statScore => 'POINTS';

  @override
  String get statMoves => 'MOVES';

  @override
  String get statTime => 'TIME';

  @override
  String get statPieces => 'PIECES';

  @override
  String get statGoals => 'GOALS';

  @override
  String get statStreak => 'STREAK';

  @override
  String get trayPieces => 'PIECES';

  @override
  String get trayNextStack => 'NEXT STACK';

  @override
  String messagePointsGained(int points) {
    return '+$points POINTS';
  }

  @override
  String get gameUndo => 'Undo';

  @override
  String get gameRedo => 'Redo';

  @override
  String get gamePause => 'Pause';

  @override
  String get gameRotateClockwise => 'Rotate clockwise';

  @override
  String get gameRotateCounterclockwise => 'Rotate counterclockwise';

  @override
  String gameTrayPieceLabel(int number) {
    return 'Piece $number';
  }

  @override
  String get gameBoardLabel => 'Game board';

  @override
  String get gameLoadError => 'The game could not be loaded.';

  @override
  String get gameMoveRejected => 'That move is not allowed.';

  @override
  String get pauseTitle => 'PAUSED';

  @override
  String get pauseResume => 'Resume';

  @override
  String get pauseRestart => 'Restart';

  @override
  String get pauseExit => 'Exit to menu';

  @override
  String get resultVictory => 'VICTORY!';

  @override
  String get resultDefeat => 'GAME OVER';

  @override
  String get resultNextLevel => 'Next level';

  @override
  String get resultNewGame => 'New game';

  @override
  String get resultRetry => 'Retry';

  @override
  String get resultHome => 'Back to home';

  @override
  String resultStarsLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
      zero: 'No stars',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageSection => 'LANGUAGE';

  @override
  String get settingsLanguageSystem => 'Automatic';

  @override
  String get languageEs => 'Español';

  @override
  String get languageEn => 'English';

  @override
  String get settingsAudioSection => 'SOUND';

  @override
  String get settingsMuteSound => 'Mute sound effects';

  @override
  String get settingsMuteMusic => 'Mute music';

  @override
  String get settingsSoundVolume => 'Game sounds volume';

  @override
  String get settingsMusicVolume => 'Music volume';

  @override
  String get settingsMusicTrack => 'Background music';

  @override
  String get musicTrackGuitar => 'Guitar';

  @override
  String get musicTrackUkulele => 'Ukulele';

  @override
  String get musicTrackPiano => 'Piano';

  @override
  String get settingsThemeSection => 'THEME';

  @override
  String themeName(String theme) {
    String _temp0 = intl.Intl.selectLogic(theme, {
      'default': 'Dark Mode',
      'light': 'Light Mode',
      'paper': 'Paper',
      'neon': 'Neon',
      'candy': 'Candy',
      'pixel': 'Pixel',
      'other': '$theme',
    });
    return '$_temp0';
  }

  @override
  String themeUnlockedAlert(String theme) {
    return 'Theme unlocked: $theme! You can now choose it in Settings.';
  }

  @override
  String themeUnlockLevels(String game, int current, int target) {
    return '$game: $current/$target levels';
  }

  @override
  String themeUnlockScore(String game, int current, int target) {
    return '$game: $current/$target pts';
  }

  @override
  String themeLockedTooltip(String theme) {
    return '$theme (locked)';
  }

  @override
  String get settingsResetProgress => 'Reset progress on this device';

  @override
  String get settingsResetNote =>
      'If you are logged in, the next sync brings your account\'s progress back.';

  @override
  String get settingsResetButton => 'Reset';

  @override
  String settingsResetGameLabel(String game) {
    return 'Reset progress of $game';
  }

  @override
  String settingsResetConfirmTitle(String game) {
    return 'Reset $game?';
  }

  @override
  String settingsResetConfirmBody(String game) {
    return 'This deletes your progress in $game on this device. If you are logged in, the next sync brings your account\'s progress back.';
  }

  @override
  String get settingsResetDone => 'Progress reset.';

  @override
  String get settingsOfflineNote =>
      'This is an offline build: your progress stays on this device.';

  @override
  String get authTitle => 'Account';

  @override
  String get authLogin => 'Sign in';

  @override
  String get authRegister => 'Register';

  @override
  String get authEmail => 'Email';

  @override
  String get authUsername => 'Username';

  @override
  String get authPassword => 'Password';

  @override
  String get authSubmitLogin => 'Sign in';

  @override
  String get authSubmitRegister => 'Create account';

  @override
  String get authSignedIn => 'You are signed in.';

  @override
  String get authLogout => 'Log out';

  @override
  String get authLogoutNote =>
      'Logging out keeps your progress on this device.';

  @override
  String get authInvalidCredentials => 'Wrong email or password.';

  @override
  String get authEmailTaken => 'That email is already registered.';

  @override
  String get authUsernameTaken => 'That username is already taken.';

  @override
  String get authInvalidData =>
      'The server did not accept these data. Check the fields.';

  @override
  String get errorRequired => 'This field is required';

  @override
  String get errorInvalidEmail => 'Enter a valid email';

  @override
  String errorUsernameLength(int min, int max) {
    return 'Use $min to $max characters';
  }

  @override
  String get errorUsernameCharacters => 'Only letters, numbers, _ and -';

  @override
  String errorPasswordLength(int min, int max) {
    return 'Use $min to $max bytes (accented letters count as 2)';
  }

  @override
  String get errorNetwork => 'No connection. Try again.';

  @override
  String get errorOffline => 'This build has no server.';

  @override
  String get errorSessionExpired => 'Your session expired. Sign in again.';

  @override
  String get errorStorage =>
      'The device could not save the data. Free some space and try again.';

  @override
  String get errorUnreadable => 'The saved data could not be read.';

  @override
  String get errorNoSavedGame => 'There is no saved game.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String get leaderboardOverall => 'Overall';

  @override
  String leaderboardLevel(int number) {
    return 'Level $number';
  }

  @override
  String get leaderboardLoadError => 'The leaderboard could not be loaded.';

  @override
  String get leaderboardEmpty => 'No scores yet.';

  @override
  String leaderboardPoints(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString pts';
  }

  @override
  String leaderboardStars(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString ★';
  }

  @override
  String get rejectPieceDoesNotFit => 'That piece does not fit there.';

  @override
  String get rejectPieceUnavailable => 'That piece is not available.';

  @override
  String get rejectPieceAlreadyPlaced => 'That piece is already on the board.';

  @override
  String get rejectPieceNotPlaced => 'That piece is not on the board.';

  @override
  String get rejectCellOutsideBoard => 'That cell is outside the board.';

  @override
  String get rejectCellNotEmpty => 'That cell is already taken.';

  @override
  String get rejectNothingMoves => 'Nothing moves that way.';

  @override
  String get rejectNothingToUndo => 'There is nothing to undo.';

  @override
  String get rejectNothingToRedo => 'There is nothing to redo.';

  @override
  String get rejectNoUndosLeft =>
      'You cannot undo any more moves in this game.';

  @override
  String get rejectGamePaused => 'The game is paused.';

  @override
  String get rejectGameFinished => 'The game is over.';

  @override
  String gameBoardSummary(int filled, int total) {
    return '$filled of $total cells filled';
  }
}
