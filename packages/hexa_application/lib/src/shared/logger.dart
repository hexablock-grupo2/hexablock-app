import 'app_error.dart';

/// Output port that writes to the log.
///
/// Only the logging decorators use it: business code never logs.
abstract interface class ILogger {
  /// Writes a normal event, such as a use case that finished.
  void info(String message);

  /// Writes a failure, with the [error] a use case returned.
  void error(String message, AppError error);
}
