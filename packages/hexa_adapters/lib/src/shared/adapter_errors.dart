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
}
