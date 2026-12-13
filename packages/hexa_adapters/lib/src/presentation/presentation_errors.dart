import 'package:hexa_application/hexa_application.dart';

/// The failures that only the view models can tell apart, as [AppError]
/// values with a fixed code that the screens translate.
abstract final class PresentationErrors {
  /// The gesture is not a move of this game, so no use case was called.
  static const AppError gestureIgnored = AppError(
    'gesture-ignored',
    'The gesture is not a move of this game.',
  );

  /// Another action of the same view model is still running.
  static const AppError busy = AppError(
    'busy',
    'Another action is still running.',
  );

  /// A form has field errors, so nothing was sent.
  static const AppError invalidForm = AppError(
    'invalid-form',
    'The form has errors.',
  );

  /// The app has no translation for the chosen language.
  static const AppError unsupportedLanguage = AppError(
    'unsupported-language',
    'The language is not supported.',
  );

  /// The game is not registered in the variant catalog.
  static const AppError unknownGame = AppError(
    'unknown-game',
    'The game is not registered.',
  );

  /// The finished level was the last one.
  static const AppError noNextLevel = AppError(
    'no-next-level',
    'There is no next level.',
  );

  /// The chosen theme has not been unlocked yet.
  static const AppError themeLocked = AppError(
    'theme-locked',
    'That theme is still locked.',
  );
}
