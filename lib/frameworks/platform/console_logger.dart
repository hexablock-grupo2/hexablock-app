import 'dart:developer' as developer;

import 'package:hexa_application/hexa_application.dart';

/// Writes one log line: the [message] and its severity [level].
typedef LogSink = void Function(String message, int level);

/// Writes the log with `dart:developer`, so it shows in the IDE and in
/// `adb logcat`.
final class ConsoleLogger implements ILogger {
  const ConsoleLogger({this._sink = _developerLog});

  /// Severity of a normal event and of a failure, as in `package:logging`.
  static const int infoLevel = 800;
  static const int errorLevel = 1000;

  final LogSink _sink;

  @override
  void info(String message) => _sink(message, infoLevel);

  @override
  void error(String message, AppError error) =>
      _sink('$message: ${error.code} (${error.message})', errorLevel);

  static void _developerLog(String message, int level) =>
      developer.log(message, name: 'hexablock', level: level);
}
