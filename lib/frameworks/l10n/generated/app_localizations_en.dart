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
  String get homeSettingsTooltip => 'Settings';

  @override
  String get variantHintLines => 'Place pieces and complete lines on 3 axes';

  @override
  String get variantHintFit => 'Fit every piece into the closed shape';

  @override
  String get variantHintSort => 'Stack chips and merge same-colour stacks';

  @override
  String get variantHintMerge =>
      'Slide in 6 directions and merge equal numbers';

  @override
  String get homeLoadError => 'The games could not be loaded.';

  @override
  String get homeRetry => 'Retry';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageSection => 'LANGUAGE';

  @override
  String get settingsLanguageSystem => 'Automatic';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsAudioSection => 'SOUND';

  @override
  String get settingsMuteSound => 'Mute sound effects';

  @override
  String get settingsMuteMusic => 'Mute music';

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
  String levelLockedLabel(int number) {
    return 'Level $number locked';
  }

  @override
  String get levelLoadError => 'The levels could not be loaded.';

  @override
  String get hudScore => 'POINTS';

  @override
  String get hudBest => 'BEST';

  @override
  String get hudLevel => 'LEVEL';

  @override
  String get hudPieces => 'PIECES';

  @override
  String get hudGoals => 'GOAL';

  @override
  String get hudMoves => 'MOVES';

  @override
  String get gameTrayPieces => 'PIECES';

  @override
  String get gameTrayNextStack => 'NEXT STACK';

  @override
  String get gameTrayNextTiles => 'NEW RANDOM TILE';

  @override
  String gameMessagePoints(int points) {
    return '+$points POINTS';
  }

  @override
  String get gameMessageGoal => 'STACK COMPLETE · +1 GOAL';

  @override
  String get gameUndo => 'Undo';

  @override
  String get gameRedo => 'Redo';

  @override
  String get gamePause => 'Pause';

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
  String get errorRequired => 'This field is required';

  @override
  String get errorInvalidEmail => 'Enter a valid email';

  @override
  String errorUsernameLength(int min, int max) {
    return 'Use $min to $max characters';
  }

  @override
  String get errorUsernameCharacters => 'Only letters, numbers and _';

  @override
  String errorPasswordTooShort(int min) {
    return 'At least $min characters';
  }

  @override
  String get authInvalidCredentials => 'Wrong email or password.';

  @override
  String get authEmailTaken => 'That email is already registered.';

  @override
  String get authNetwork => 'No connection. Try again.';

  @override
  String authWelcome(String username) {
    return 'Hi, $username!';
  }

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
}
