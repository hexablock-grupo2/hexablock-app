import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variant.dart';
import '../support/recording_listener.dart';
import '../support/result_helpers.dart';

void main() {
  late PebbleScoring scoring;

  GameEngine<Pebble, DropPebble, PebbleState> engineWith({
    int radius = 1,
    List<Pebble> pieces = const [Pebble(2), Pebble(3), Pebble(4)],
  }) {
    scoring = PebbleScoring();
    return GameEngine(
      PebbleRules(HexagonShape(radius), FixedPieceSource(pieces)),
      scoring,
    );
  }

  DropPebble dropAt(int q, int r) => DropPebble(HexCoord(q, r));

  group('GameEngine', () {
    test('should_start_with_no_points_no_moves_and_an_empty_board_when_a_game_begins', () {
      // Arrange
      final engine = engineWith();

      // Act
      final start = engine.start();

      // Assert
      expect(start.score, Score.zero);
      expect(start.moves, 0);
      expect(start.undos, 0);
      expect(start.outcome, GameOutcome.inProgress);
      expect(occupiedCells(start.state.board()), isEmpty);
    });

    test('should_add_policy_points_when_move_is_accepted', () {
      // Arrange
      final engine = engineWith();
      final start = engine.start();

      // Act
      final turn = successOf(engine.play(start, dropAt(0, 0), Duration.zero));

      // Assert
      expect(turn.snapshot.score, const Score(2));
      expect(turn.snapshot.moves, 1);
    });

    test('should_accumulate_points_when_several_moves_are_accepted', () {
      // Arrange
      final engine = engineWith();
      final first = successOf(
        engine.play(engine.start(), dropAt(0, 0), Duration.zero),
      );

      // Act
      final second = successOf(
        engine.play(first.snapshot, dropAt(1, 0), Duration.zero),
      );

      // Assert
      expect(second.snapshot.score, const Score(5));
      expect(second.snapshot.moves, 2);
    });

    test('should_leave_the_given_snapshot_unchanged_when_a_move_is_played', () {
      // Arrange
      final engine = engineWith();
      final start = engine.start();

      // Act
      final turn = successOf(engine.play(start, dropAt(0, 0), Duration.zero));

      // Assert
      expect(start.moves, 0);
      expect(start.score, Score.zero);
      expect(occupiedCells(start.state.board()), isEmpty);
      expect(occupiedCells(turn.snapshot.state.board()), hasLength(1));
    });

    test('should_keep_the_undos_used_when_a_move_is_accepted', () {
      // Arrange
      final engine = engineWith();
      final current = GameSnapshot(
        state: engine.start().state,
        score: Score.zero,
        outcome: GameOutcome.inProgress,
        moves: 4,
        undos: 2,
      );

      // Act
      final turn = successOf(engine.play(current, dropAt(0, 0), Duration.zero));

      // Assert
      expect(turn.snapshot.undos, 2);
      expect(turn.snapshot.moves, 5);
    });

    test('should_notify_listeners_with_turn_events_when_move_is_accepted', () {
      // Arrange
      final engine = engineWith();
      final listener = RecordingListener();
      engine.addListener(listener);

      // Act
      final turn = successOf(
        engine.play(engine.start(), dropAt(0, 0), Duration.zero),
      );

      // Assert
      expect(listener.names, ['pebble-placed']);
      expect(turn.events.map((e) => e.name()), ['pebble-placed']);
    });

    test('should_notify_every_listener_when_several_are_added', () {
      // Arrange
      final engine = engineWith();
      final first = RecordingListener();
      final second = RecordingListener();
      engine
        ..addListener(first)
        ..addListener(second);

      // Act
      final result = engine.play(engine.start(), dropAt(0, 0), Duration.zero);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(first.names, ['pebble-placed']);
      expect(second.names, ['pebble-placed']);
    });

    test('should_notify_move_was_rejected_when_rules_reject', () {
      // Arrange
      final engine = engineWith();
      final listener = RecordingListener();
      engine.addListener(listener);

      // Act
      final result = engine.play(
        engine.start(),
        const DropPebble(HexCoord(9, 9)),
        Duration.zero,
      );

      // Assert
      expect(failureOf(result), PebbleRules.offBoard);
      expect(listener.names, ['move-rejected']);
      final event = listener.events.single as MoveWasRejected;
      expect(event.reason, PebbleRules.offBoard);
    });

    test('should_not_score_when_rules_reject', () {
      // Arrange
      final engine = engineWith();
      final start = engine.start();
      final taken = successOf(engine.play(start, dropAt(0, 0), Duration.zero))
          .snapshot;
      scoring.lastStats = null;

      // Act
      final result = engine.play(taken, dropAt(0, 0), Duration.zero);

      // Assert
      expect(failureOf(result), PebbleRules.cellTaken);
      expect(scoring.lastStats, isNull);
      expect(taken.score, const Score(2));
    });

    test('should_append_game_over_when_turn_ends_the_game', () {
      // Arrange
      final engine = engineWith(radius: 0);
      final listener = RecordingListener();
      engine.addListener(listener);

      // Act
      final turn = successOf(
        engine.play(engine.start(), dropAt(0, 0), Duration.zero),
      );

      // Assert
      expect(listener.names, ['pebble-placed', 'game-over']);
      final over = turn.events.last as GameOver;
      expect(over.outcome, GameOutcome.victory);
      expect(turn.snapshot.outcome, GameOutcome.victory);
    });

    test('should_append_game_over_with_defeat_when_turn_loses_the_game', () {
      // Arrange
      final engine = engineWith(pieces: const [Pebble(0)]);

      // Act
      final turn = successOf(
        engine.play(engine.start(), dropAt(0, 0), Duration.zero),
      );

      // Assert
      final over = turn.events.last as GameOver;
      expect(over.outcome, GameOutcome.defeat);
      expect(turn.snapshot.outcome, GameOutcome.defeat);
    });

    test('should_not_append_game_over_when_game_goes_on', () {
      // Arrange
      final engine = engineWith();

      // Act
      final turn = successOf(
        engine.play(engine.start(), dropAt(0, 0), Duration.zero),
      );

      // Assert
      expect(turn.events.whereType<GameOver>(), isEmpty);
      expect(turn.snapshot.outcome, GameOutcome.inProgress);
    });

    test(
      'should_give_scoring_the_events_with_game_over_at_the_end_when_game_ends',
      () {
        // Arrange
        final engine = engineWith(radius: 0);

        // Act
        final result = engine.play(engine.start(), dropAt(0, 0), Duration.zero);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(scoring.lastEvents.map((e) => e.name()), [
          'pebble-placed',
          'game-over',
        ]);
      },
    );

    test(
      'should_give_scoring_the_move_count_and_elapsed_time_when_move_is_played',
      () {
        // Arrange
        final engine = engineWith();
        final first = successOf(
          engine.play(engine.start(), dropAt(0, 0), Duration.zero),
        );

        // Act
        final second = engine.play(
          first.snapshot,
          dropAt(1, 0),
          const Duration(seconds: 12),
        );

        // Assert
        expect(second.isSuccess, isTrue);
        expect(scoring.lastStats?.moves, 2);
        expect(scoring.lastStats?.elapsed, const Duration(seconds: 12));
      },
    );
  });
}
