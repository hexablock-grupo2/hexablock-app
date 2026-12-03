import 'package:meta/meta.dart';

/// Why a use case could not do what it was asked: a [code] that the screens
/// check and a [message] for the log.
///
/// Use cases return it inside a `Result` instead of throwing, so the caller
/// always sees in the type that a request can fail. Exceptions are kept for
/// programming errors.
@immutable
final class AppError {
  const AppError(this.code, this.message);

  /// Stable identifier, such as `no-active-game` or `network`. A screen
  /// chooses its translated text from it; it never shows [message].
  final String code;

  /// Explanation for developers, written to the log.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is AppError && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => 'AppError($code: $message)';
}
