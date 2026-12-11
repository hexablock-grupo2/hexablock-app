import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Why a use case could not do what it was asked: a [code] that the screens
/// check and a [message] for the log.
///
/// Use cases return it inside a `Result` instead of throwing, so the caller
/// always sees in the type that a request can fail. Exceptions are kept for
/// programming errors.
@immutable
final class AppError {
  const AppError(this.code, this.message) : isRefusal = false;

  /// There is no saved game to play, undo, redo or pause.
  const AppError.noActiveGame()
    : this('no-active-game', 'There is no game in progress.');

  /// The device could not write what had to be saved: it may be full. The
  /// repositories answer it for any failed write, so every screen can show
  /// the same warning ("free some space and try again").
  const AppError.storageUnavailable()
    : this('storage-unavailable', 'The device could not save the data.');

  /// The game refused the request, for [reason]: the move breaks the rules,
  /// the game is paused or over, or there is nothing to undo. The code is
  /// the reason's, so the screen can tell the player why.
  AppError.rejected(RejectionReason reason)
    : code = reason.code,
      message = 'The game refused the request: ${reason.code}.',
      isRefusal = true;

  /// Stable identifier, such as `no-active-game` or `network`. A screen
  /// chooses its translated text from it; it never shows [message].
  final String code;

  /// Explanation for developers, written to the log.
  final String message;

  /// Whether the game said no, so nothing went wrong. Two errors with the
  /// same code and message are equal whatever this says.
  final bool isRefusal;

  @override
  bool operator ==(Object other) =>
      other is AppError && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => 'AppError($code: $message)';
}
