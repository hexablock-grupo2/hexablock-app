import 'package:hexa_application/hexa_application.dart';

/// The failures that only layer 3 can tell apart, as [AppError] values with
/// a fixed code, so every screen can react to them the same way.
///
/// Layer 2 already has its own (`no-active-game`, `storage-unavailable`, the
/// engine's rejections). These ones come from talking to the outside world.
abstract final class AdapterErrors {
  /// The server could not be reached: no connection, a timeout or a server
  /// that does not answer. Repeating the request later may work, so
  /// [ErrorHandlingDecorator] retries it where repeating is safe.
  static const AppError networkUnavailable = AppError(
    'network-unavailable',
    'The server could not be reached. Check the connection and try again.',
  );

  /// The app has no server to talk to (it was built without an API address).
  /// Unlike [networkUnavailable] it is answered at once and never retried:
  /// repeating the request cannot change it.
  static const AppError offline = AppError(
    'offline',
    'This app works offline: there is no server to talk to.',
  );

  /// The server answered, but not with something this app understands: a
  /// success whose body is not the JSON the route promises. Repeating the
  /// request will not help, so it is not retried.
  static const AppError invalidResponse = AppError(
    'invalid-response',
    'The server answered with data the app cannot read.',
  );

  /// The request cannot be written as a URL (a route part such as `..`), so
  /// nothing was sent. It is a mistake in the app, not a failure of the
  /// network.
  static const AppError invalidRequest = AppError(
    'invalid-request',
    'The request cannot be sent: its route is not valid.',
  );

  /// The request needs an account and there is no valid session: nobody is
  /// logged in, or the server refused the refresh token. The player has to
  /// log in again. It has the code the server uses for the same case.
  static const AppError unauthenticated = AppError(
    'unauthenticated',
    'The session is not valid. Log in again.',
  );

  /// An adapter threw an exception nobody expected (from a plugin, for
  /// example). [ErrorHandlingDecorator] turns it into this failure, so the
  /// app shows a message instead of stopping.
  static const AppError unexpected = AppError(
    'unexpected',
    'Something went wrong. Try again.',
  );

  /// What was saved on the device cannot be read: the device failed, or the
  /// data is not what this version of the app writes. It is never replaced
  /// in silence, so the player does not lose anything without knowing.
  static const AppError unreadableData = AppError(
    'unreadable-data',
    'The saved data could not be read.',
  );

  /// There is no level with the asked id. It has the same code as the
  /// server's answer for an unknown level. An endless game gives it too when
  /// someone asks it for a level.
  static const AppError levelNotFound = AppError(
    'level-not-found',
    'There is no level with that id.',
  );

  /// A level file or a server answer is not a valid level. [message] says
  /// what is wrong with it, for the log.
  static AppError invalidLevel(String message) =>
      AppError('invalid-level', message);

  /// A game with levels was asked to start without choosing one.
  static const AppError levelRequired = AppError(
    'level-required',
    'This game needs a level to start.',
  );
}
