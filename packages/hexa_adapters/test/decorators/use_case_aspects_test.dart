import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/recording_logger.dart';
import '../support/scripted_command.dart';
import '../support/test_clocks.dart';

void main() {
  const offline = Failure<String, AppError>(AdapterErrors.networkUnavailable);
  const pong = Success<String, AppError>('pong');

  late RecordingLogger logger;
  late UseCaseAspects aspects;

  setUp(() {
    logger = RecordingLogger();
    aspects = UseCaseAspects(
      logger,
      SteppingClock(const Duration(milliseconds: 1)),
      retryDelay: Duration.zero,
    );
  });

  group('UseCaseAspects', () {
    test(
      'should_log_final_result_after_retry_when_wrapped_by_aspects',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>([offline, pong]);
        final wrapped = aspects.command(inner, networkRetries: 1);

        // Act
        final result = await wrapped.execute(const Ping(1));

        // Assert
        expect(result, pong);
        expect(inner.calls, 2);
        expect(logger.infos, [
          'Ping started: Ping#1',
          'Ping could not reach the server, trying again',
          'Ping succeeded in 1 ms: pong',
        ]);
        expect(logger.errors, isEmpty);
      },
    );

    test('should_log_one_failure_when_retries_are_used_up', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(offline);
      final wrapped = aspects.command(inner, networkRetries: 1);

      // Act
      final result = await wrapped.execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(inner.calls, 2);
      expect(logger.errors.map((entry) => entry.message), [
        'Ping failed in 1 ms',
      ]);
    });

    test('should_not_retry_when_no_retries_are_asked', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);
      final wrapped = aspects.command(inner);

      // Act
      final result = await wrapped.execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(inner.calls, 1);
      expect(logger.infos, ['Ping started: Ping#1']);
    });

    test(
      'should_not_retry_when_the_failure_is_not_a_network_failure',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(
          const Failure(AdapterErrors.unreadableData),
        );
        final wrapped = aspects.command(inner, networkRetries: 3);

        // Act
        final result = await wrapped.execute(const Ping(1));

        // Assert
        expectUnreadable(result);
        expect(inner.calls, 1);
      },
    );

    test('should_log_the_failure_when_the_command_throws', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.throwing(
        const FormatException('boom'),
      );
      final wrapped = aspects.command(inner);

      // Act
      final result = await wrapped.execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.unexpected);
      expect(logger.errors.map((entry) => entry.message), [
        'Ping threw FormatException',
        'Ping failed in 1 ms',
      ]);
    });

    test('should_use_the_given_descriptions_when_logging_a_command', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);
      final wrapped = aspects.command(
        inner,
        describeRequest: Optional.of((Ping request) => 'id ${request.id}'),
        describeResponse: Optional.of(
          (String response) => response.length.toString(),
        ),
      );

      // Act
      final result = await wrapped.execute(const Ping(7));

      // Assert
      expect(result, pong);
      expect(logger.infos, ['Ping started: id 7', 'Ping succeeded in 1 ms: 4']);
    });

    test('should_log_final_result_after_retry_when_wrapping_a_query', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);
      final wrapped = aspects.query(inner, networkRetries: 1);

      // Act
      final result = await wrapped.execute(const Ping(1));

      // Assert
      expect(result, pong);
      expect(inner.calls, 2);
      expect(logger.infos.last, 'Ping succeeded in 1 ms: pong');
      expect(logger.errors, isEmpty);
    });

    test('should_not_retry_when_a_query_asks_for_no_retries', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);
      final wrapped = aspects.query(inner);

      // Act
      final result = await wrapped.execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(inner.calls, 1);
    });

    test('should_use_the_given_descriptions_when_logging_a_query', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);
      final wrapped = aspects.query(
        inner,
        describeRequest: Optional.of((Ping request) => 'id ${request.id}'),
        describeResponse: Optional.of(
          (String response) => response.toUpperCase(),
        ),
      );

      // Act
      final result = await wrapped.execute(const Ping(2));

      // Assert
      expect(result, pong);
      expect(logger.infos, [
        'Ping started: id 2',
        'Ping succeeded in 1 ms: PONG',
      ]);
    });

    test('should_reject_negative_retries_when_wrapping', () {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);

      // Act
      void wrapCommand() => aspects.command(inner, networkRetries: -1);
      void wrapQuery() => aspects.query(inner, networkRetries: -1);

      // Assert
      expect(wrapCommand, throwsArgumentError);
      expect(wrapQuery, throwsArgumentError);
    });
  });
}
