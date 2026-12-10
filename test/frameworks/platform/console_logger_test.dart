import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/platform/console_logger.dart';

void main() {
  group('ConsoleLogger', () {
    test('should_write_the_message_as_info_when_an_event_is_logged', () {
      // Arrange
      final lines = <(String, int)>[];
      final logger = ConsoleLogger(
        sink: (message, level) {
          lines.add((message, level));
        },
      );

      // Act
      logger.info('StartGame started');

      // Assert
      expect(lines, [('StartGame started', ConsoleLogger.infoLevel)]);
    });

    test('should_write_the_error_code_when_a_failure_is_logged', () {
      // Arrange
      final lines = <(String, int)>[];
      final logger = ConsoleLogger(
        sink: (message, level) {
          lines.add((message, level));
        },
      );

      // Act
      logger.error('StartGame failed', const AppError.noActiveGame());

      // Assert
      expect(lines, [
        (
          'StartGame failed: no-active-game (There is no game in progress.)',
          ConsoleLogger.errorLevel,
        ),
      ]);
    });

    test('should_not_throw_when_the_default_sink_is_used', () {
      // Arrange
      const logger = ConsoleLogger();

      // Act
      void act() {
        logger.info('hello');
        logger.error('failed', const AppError.noActiveGame());
      }

      // Assert
      expect(act, returnsNormally);
    });
  });
}
