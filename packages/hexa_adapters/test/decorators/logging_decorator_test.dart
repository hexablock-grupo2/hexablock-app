import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/recording_logger.dart';
import '../support/scripted_command.dart';
import '../support/test_clocks.dart';

void main() {
  const failure = AppError('network-unavailable', 'offline');

  late RecordingLogger logger;
  late SteppingClock clock;

  setUp(() {
    logger = RecordingLogger();
    clock = SteppingClock(const Duration(milliseconds: 5));
  });

  group('LoggingDecorator', () {
    test(
      'should_log_input_output_and_duration_when_command_succeeds',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(
          const Success('pong'),
        );
        final decorated = LoggingDecorator.command(
          inner,
          logger: logger,
          clock: clock,
        );

        // Act
        final result = await decorated.execute(const Ping(7));

        // Assert
        expect(valueOf(result), 'pong');
        expect(logger.infos, [
          'Ping started: Ping#7',
          'Ping succeeded in 5 ms: pong',
        ]);
        expect(logger.errors, isEmpty);
      },
    );

    test('should_log_the_error_and_duration_when_command_fails', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(
        const Failure(failure),
      );
      final decorated = LoggingDecorator.command(
        inner,
        logger: logger,
        clock: clock,
      );

      // Act
      final result = await decorated.execute(const Ping(1));

      // Assert
      expect(errorOf(result), failure);
      expect(logger.errors.single.message, 'Ping failed in 5 ms');
      expect(logger.errors.single.error, failure);
      expect(logger.infos, ['Ping started: Ping#1']);
    });

    test('should_return_inner_result_unchanged_when_wrapping', () async {
      // Arrange
      final success = ScriptedCommand<Ping, String>.answering(
        const Success('pong'),
      );
      final broken = ScriptedCommand<Ping, String>.answering(
        const Failure(failure),
      );

      // Act
      final fromSuccess = await LoggingDecorator.command(
        success,
        logger: logger,
        clock: clock,
      ).execute(const Ping(1));
      final fromFailure = await LoggingDecorator.command(
        broken,
        logger: logger,
        clock: clock,
      ).execute(const Ping(1));

      // Assert
      expect(fromSuccess, await success.execute(const Ping(1)));
      expect(fromFailure, await broken.execute(const Ping(1)));
    });

    test(
      'should_pass_the_request_to_the_inner_use_case_when_executed',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(
          const Success('pong'),
        );
        final decorated = LoggingDecorator.command(
          inner,
          logger: logger,
          clock: clock,
        );

        // Act
        final result = await decorated.execute(const Ping(9));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(inner.requests.single.id, 9);
      },
    );

    test(
      'should_write_what_the_describe_functions_say_when_they_are_given',
      () async {
        // Arrange
        final inner = ScriptedCommand<Ping, String>.answering(
          const Success('pong'),
        );
        final decorated = LoggingDecorator.command(
          inner,
          logger: logger,
          clock: clock,
          describeRequest: Optional.of((Ping request) => 'id=${request.id}'),
          describeResponse: Optional.of(
            (String response) => response.toUpperCase(),
          ),
        );

        // Act
        final result = await decorated.execute(const Ping(3));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(logger.infos, [
          'Ping started: id=3',
          'Ping succeeded in 5 ms: PONG',
        ]);
      },
    );

    test('should_log_the_same_way_when_wrapping_a_query', () async {
      // Arrange
      final inner = ScriptedCommand<Ping, String>.answering(
        const Success('pong'),
      );
      final decorated = LoggingDecorator.query(
        inner,
        logger: logger,
        clock: clock,
      );

      // Act
      final result = await decorated.execute(const Ping(2));

      // Assert
      expect(valueOf(result), 'pong');
      expect(logger.infos, hasLength(2));
    });
  });

  group('ActiveGameLogFormatter', () {
    const formatter = ActiveGameLogFormatter<NumberTile, MergeState>();

    ActiveGameResponse<MergeState> responseOf(MergeState state) =>
        ActiveGameResponse(
          levelId: const Optional.empty(),
          snapshot: GameSnapshot(
            state: state,
            score: const Score(12),
            outcome: GameOutcome.inProgress,
            moves: 3,
            undos: 0,
          ),
          paused: false,
          playedTime: const Optional.empty(),
          canUndo: false,
          canRedo: false,
          result: const Optional.empty(),
        );

    test('should_draw_the_board_when_active_game_is_logged', () {
      // Arrange
      final board = HexBoard<NumberTile>.empty(HexagonShape(1))
          .put(const HexCoord(0, 0), NumberTile(2))
          .put(const HexCoord(1, -1), NumberTile(4));

      // Act
      final line = formatter.format(responseOf(MergeState(board)));

      // Assert
      expect(
        line,
        'moves 3, score 12, inProgress, board '
        '(0, 0)=NumberTile(2) (1, -1)=NumberTile(4)',
      );
    });

    test('should_say_empty_when_the_board_holds_nothing', () {
      // Arrange
      final state = MergeState(HexBoard<NumberTile>.empty(HexagonShape(1)));

      // Act
      final line = formatter.format(responseOf(state));

      // Assert
      expect(line, 'moves 3, score 12, inProgress, board empty');
    });

    test(
      'should_log_the_board_after_every_move_when_used_as_describe_response',
      () async {
        // Arrange
        final state = MergeState(
          HexBoard<NumberTile>.empty(HexagonShape(1))
              .put(const HexCoord(0, 0), NumberTile(8)),
        );
        final inner =
            ScriptedCommand<Ping, ActiveGameResponse<MergeState>>.answering(
              Success(responseOf(state)),
            );
        final decorated = LoggingDecorator.command(
          inner,
          logger: logger,
          clock: clock,
          describeResponse: Optional.of(formatter.format),
        );

        // Act
        final result = await decorated.execute(const Ping(1));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(logger.infos.last, contains('(0, 0)=NumberTile(8)'));
      },
    );
  });
}
