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

  setUp(() {
    logger = RecordingLogger();
  });

  ErrorHandlingDecorator<Ping, String> commandOf(
    ScriptedCommand<Ping, String> inner, {
    int retries = 0,
  }) => ErrorHandlingDecorator.command(
    inner,
    logger: logger,
    networkRetries: retries,
    retryDelay: Duration.zero,
  );

  group('ErrorHandlingDecorator', () {
    test(
      'should_answer_unexpected_app_error_when_inner_throws_an_exception',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.throwing(
          const FormatException('plugin failed'),
        );

        // Act
        final result = await commandOf(inner).execute(const Ping(1));

        // Assert
        expect(errorOf(result), AdapterErrors.unexpected);
      },
    );

    test('should_log_only_the_exception_type_when_inner_throws', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.throwing(
        const FormatException('secret user data'),
      );

      // Act
      final result = await commandOf(inner).execute(const Ping(1));

      // Assert
      expect(result.isSuccess, isFalse);
      expect(logger.errors.single.message, 'Ping threw FormatException');
      expect(logger.errors.single.message, isNot(contains('secret')));
      expect(logger.errors.single.error, AdapterErrors.unexpected);
    });

    test(
      'should_let_error_propagate_when_inner_has_a_programming_error',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.throwing(StateError('bug'));

        // Act
        final result = commandOf(inner).execute(const Ping(1));

        // Assert
        await expectLater(result, throwsA(isA<StateError>()));
        expect(logger.errors, isEmpty);
      },
    );

    test('should_return_the_result_unchanged_when_inner_succeeds', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);

      // Act
      final result = await commandOf(inner, retries: 2).execute(const Ping(1));

      // Assert
      expect(result, pong);
      expect(inner.calls, 1);
      expect(logger.infos, isEmpty);
      expect(logger.errors, isEmpty);
    });

    test(
      'should_retry_once_when_network_is_unavailable_and_retry_is_on',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>([offline, pong]);

        // Act
        final result = await commandOf(
          inner,
          retries: 1,
        ).execute(const Ping(1));

        // Assert
        expect(result, pong);
        expect(inner.calls, 2);
        expect(logger.infos, ['Ping could not reach the server, trying again']);
      },
    );

    test(
      'should_answer_network_unavailable_when_retries_are_used_up',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(offline);

        // Act
        final result = await commandOf(
          inner,
          retries: 2,
        ).execute(const Ping(1));

        // Assert
        expect(errorOf(result), AdapterErrors.networkUnavailable);
        expect(inner.calls, 3);
      },
    );

    test('should_not_retry_when_retry_is_off', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);

      // Act
      final result = await commandOf(inner).execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(inner.calls, 1);
    });

    test(
      'should_not_retry_when_the_failure_is_not_a_network_failure',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(
          const Failure(AdapterErrors.unreadableData),
        );

        // Act
        final result = await commandOf(
          inner,
          retries: 3,
        ).execute(const Ping(1));

        // Assert
        expectUnreadable(result);
        expect(inner.calls, 1);
      },
    );

    test('should_send_the_same_request_again_when_retrying', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);

      // Act
      final result = await commandOf(inner, retries: 1).execute(const Ping(5));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(inner.requests.map((request) => request.id), [5, 5]);
    });

    test('should_answer_unexpected_when_the_retry_throws', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([
        offline,
        const FormatException('second attempt'),
      ]);

      // Act
      final result = await commandOf(inner, retries: 3).execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.unexpected);
      expect(inner.calls, 2);
    });

    test('should_wait_the_retry_delay_when_network_is_unavailable', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>([offline, pong]);
      final decorated = ErrorHandlingDecorator.command(
        inner,
        logger: logger,
        networkRetries: 1,
        retryDelay: const Duration(milliseconds: 30),
      );
      final watch = Stopwatch()..start();

      // Act
      final result = await decorated.execute(const Ping(1));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(25));
    });

    test('should_wait_two_seconds_between_retries_when_no_delay_is_given', () {
      // Arrange

      // Act
      const delay = ErrorHandlingDecorator.defaultRetryDelay;

      // Assert
      expect(delay, const Duration(seconds: 2));
    });

    test('should_reject_negative_retries_when_decorating_a_command', () {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);

      // Act
      ErrorHandlingDecorator<Ping, String> build() =>
          ErrorHandlingDecorator.command(
            inner,
            logger: logger,
            networkRetries: -1,
          );

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_reject_negative_retries_when_decorating_a_query', () {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(pong);

      // Act
      ErrorHandlingDecorator<Ping, String> build() =>
          ErrorHandlingDecorator.query(
            inner,
            logger: logger,
            networkRetries: -1,
          );

      // Assert
      expect(build, throwsArgumentError);
    });

    test(
      'should_handle_failures_the_same_way_when_decorating_a_query',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>([offline, pong]);
        final decorated = ErrorHandlingDecorator.query(
          inner,
          logger: logger,
          networkRetries: 1,
          retryDelay: Duration.zero,
        );

        // Act
        final result = await decorated.execute(const Ping(1));

        // Assert
        expect(result, pong);
        expect(inner.calls, 2);
      },
    );
  });

  group('aspects together', () {
    test(
      'should_log_the_failure_when_error_handling_turned_an_exception_into_one',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.throwing(
          const FormatException('boom'),
        );
        final safe = ErrorHandlingDecorator.command(inner, logger: logger);
        final logged = LoggingDecorator.command(
          safe,
          logger: logger,
          clock: SteppingClock(const Duration(milliseconds: 1)),
        );

        // Act
        final result = await logged.execute(const Ping(1));

        // Assert
        expect(errorOf(result), AdapterErrors.unexpected);
        expect(logger.errors.map((entry) => entry.message), [
          'Ping threw FormatException',
          'Ping failed in 1 ms',
        ]);
      },
    );

    test(
      'should_log_the_final_result_after_retry_when_logging_is_outside',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>([offline, pong]);
        final safe = ErrorHandlingDecorator.command(
          inner,
          logger: logger,
          networkRetries: 1,
          retryDelay: Duration.zero,
        );
        final logged = LoggingDecorator.command(
          safe,
          logger: logger,
          clock: SteppingClock(const Duration(milliseconds: 1)),
        );

        // Act
        final result = await logged.execute(const Ping(1));

        // Assert
        expect(result, pong);
        expect(logger.errors, isEmpty);
        expect(logger.infos.last, 'Ping succeeded in 1 ms: pong');
      },
    );
  });
}
