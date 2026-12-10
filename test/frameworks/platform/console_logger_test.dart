import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/platform/console_logger.dart';

void main() {
  group('ConsoleLogger', () {
    late List<(String, int)> lines;
    late ConsoleLogger logger;

    setUp(() {
      lines = [];
      logger = ConsoleLogger(
        sink: (message, level) => lines.add((message, level)),
      );
    });

    test('should_write_the_message_as_info_when_an_event_is_logged', () {
      // Arrange

      // Act
      logger.info('StartGame started');

      // Assert
      expect(lines, [('StartGame started', ConsoleLogger.infoLevel)]);
    });

    test('should_write_the_error_code_when_a_failure_is_logged', () {
      // Arrange

      // Act
      logger.error('StartGame failed', const AppError.noActiveGame());

      // Assert
      expect(lines, [
        ('StartGame failed: no-active-game', ConsoleLogger.errorLevel),
      ]);
    });

    test('should_not_write_the_error_message_when_a_failure_is_logged', () {
      // Arrange
      const fromServer = AppError('bad-request', 'secret text from the server');

      // Act
      logger.error('Login failed', fromServer);

      // Assert
      expect(lines.single.$1, isNot(contains('secret')));
    });
  });

  group('ConsoleLogger on the console', () {
    late DebugPrintCallback original;
    late List<String?> printed;

    setUp(() {
      original = debugPrint;
      printed = [];
      debugPrint = (message, {wrapWidth}) => printed.add(message);
    });

    tearDown(() => debugPrint = original);

    test('should_print_with_debug_print_when_the_default_sink_is_used', () {
      // Arrange
      const logger = ConsoleLogger();

      // Act
      logger.info('hello');
      logger.error('failed', const AppError.noActiveGame());

      // Assert
      expect(printed, [
        'hexablock I: hello',
        'hexablock E: failed: no-active-game',
      ]);
    });
  });
}
