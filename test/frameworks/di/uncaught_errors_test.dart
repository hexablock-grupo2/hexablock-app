import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/di/uncaught_errors.dart';

import '../../support/app_rig.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryLogger logger;

  setUp(() {
    logger = MemoryLogger();
    final flutterHandler = FlutterError.onError;
    final platformHandler = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = flutterHandler;
      PlatformDispatcher.instance.onError = platformHandler;
    });
    logUncaughtErrors(logger);
  });

  test('should_log_only_the_type_when_flutter_reports_an_error', () {
    // Arrange
    final details = FlutterErrorDetails(
      exception: StateError('token-123'),
      stack: StackTrace.fromString('where it happened'),
    );

    // Act
    FlutterError.onError!(details);

    // Assert
    expect(logger.lines, [
      'Uncaught StateError: unexpected',
      'where it happened',
    ]);
  });

  test('should_log_only_the_type_when_nobody_catches_an_error', () {
    // Arrange
    final error = StateError('token-123');

    // Act
    final handled = PlatformDispatcher.instance.onError!(
      error,
      StackTrace.empty,
    );

    // Assert
    expect(handled, isTrue);
    expect(logger.lines.first, 'Uncaught StateError: unexpected');
    expect(logger.lines, isNot(contains(contains('token-123'))));
  });
}
