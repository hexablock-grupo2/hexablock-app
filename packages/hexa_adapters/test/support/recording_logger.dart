import 'package:hexa_application/hexa_application.dart';

/// An [ILogger] that remembers what it was asked to write.
final class RecordingLogger implements ILogger {
  final List<String> infos = [];
  final List<({String message, AppError error})> errors = [];

  @override
  void info(String message) => infos.add(message);

  @override
  void error(String message, AppError error) =>
      errors.add((message: message, error: error));
}
