import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/di/uncaught_errors.dart';

import '../../support/app_rig.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryLogger logger;
  late List<FlutterErrorDetails> shown;

  setUp(() {
    logger = MemoryLogger();
    shown = [];
    final flutterHandler = FlutterError.onError;
    final presenter = FlutterError.presentError;
    FlutterError.presentError = shown.add;
    final platformHandler = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = flutterHandler;
      FlutterError.presentError = presenter;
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

  test('should_show_the_whole_error_when_the_build_is_for_debugging', () {
    // Arrange
    final details = FlutterErrorDetails(exception: StateError('broken'));

    // Act
    FlutterError.onError!(details);

    // Assert
    expect(shown, [details]);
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
