import 'package:flutter/foundation.dart';
import 'package:hexa_application/hexa_application.dart';

/// Writes one log line: the [message] and its severity [level].
typedef LogSink = void Function(String message, int level);

/// Writes the log to the console with `debugPrint`, which also reaches
/// `adb logcat` in a release build (`dart:developer` does not).
///
/// A failure is logged with its code only. The message of an [AppError] can
/// be text the server sent, so it is never written. Tokens are never passed
/// to a logger.
final class ConsoleLogger implements ILogger {
  const ConsoleLogger({this._sink = _debugPrintLine});

  /// Severity of a normal event and of a failure, as in `package:logging`.
  static const int infoLevel = 800;
  static const int errorLevel = 1000;

  final LogSink _sink;

  @override
  void info(String message) => _sink(message, infoLevel);

  @override
  void error(String message, AppError error) =>
      _sink('$message: ${error.code}', errorLevel);

  static void _debugPrintLine(String message, int level) {
    final severity = level >= errorLevel ? 'E' : 'I';
    debugPrint('hexablock $severity: $message');
  }
}
