import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/pickers.dart';
import '../support/support.dart';

void main() {
  const seed = 2026;
  const levelId = LevelId('hexa-sort-3');
  const red = TileColor.red;
  const blue = TileColor.blue;
  const green = TileColor.green;

  SortLevel levelOf({int radius = 2, int goals = 1}) {
    final result = SortLevelBuilder(levelId)
        .withRadius(radius)
        .withGoals(goals)
        .withColors(const [red, blue, green])
        .build();
    return switch (result) {
      Success(:final value) => value,
      Failure(:final error) => fail('Invalid level: ${error.message}'),
    };
  }

  /// A level of radius 2 where two reds on top of eight finish the stack.
  SortState oneMoveFromTheGoal(SortLevel level) => SortState(
    boardWith(HexagonShape(level.radius), {
      const HexCoord(1, 0): ColorStack.of(red, 8),
    }),
    next: ColorStack.of(red, 2),
    goalsDone: 0,
    goalsTarget: level.goals,
  );

  group('identity and configuration', () {
    // APP-05 sort_factory #01
    test('should_report_hexa_sort_and_the_level_when_asked', () {
      // Arrange
      final factory = HexaSortFactory(levelOf());

      // Act
      final id = factory.gameId();
      final level = factory.levelId();

      // Assert
      expect(id, const GameId('hexa-sort'));
      expect(HexaSortFactory.id, id);
      expect(level, const Optional.of(levelId));
    });

    // APP-05 sort_factory #02
    test('should_offer_no_undo_redo_or_timer_when_playing_sort', () {
      // Arrange
      final session = HexaSortFactory(levelOf()).createSession(seed, gameStart);

      // Act
      final undo = session.undoable();
      final redo = session.redoable();
      final timer = session.timed();

      // Assert
      expect(undo.isPresent, isFalse);
      expect(redo.isPresent, isFalse);
      expect(timer.isPresent, isFalse);
    });

    // APP-05 sort_factory #03
    test('should_build_the_board_of_the_level_when_radius_is_given', () {
      // Arrange
      final small = HexaSortFactory(levelOf(radius: 1));
      final normal = HexaSortFactory(levelOf());

      // Act
      final smallBoard = small.createSession(seed, gameStart).current().state;
      final normalBoard = normal.createSession(seed, gameStart).current().state;

      // Assert
      expect(cellCount(smallBoard.board()), 7);
      expect(cellCount(normalBoard.board()), 19);
    });
  });

  group('start of a game', () {
    // APP-05 sort_factory #04
    test(
      'should_start_with_an_empty_board_and_the_level_goals_when_game_begins',
      () {
        // Arrange
        final factory = HexaSortFactory(levelOf(goals: 4));

        // Act
        final state = factory.createSession(seed, gameStart).current().state;

        // Assert
        expect(cellsOf(state.board()), isEmpty);
        expect(state.goalsDone, 0);
        expect(state.goalsTarget, 4);
        expect(chipsOf(state.next), everyElement(isIn([red, blue, green])));
      },
    );

    // APP-05 sort_factory #05
    test('should_offer_same_stack_when_seed_is_same', () {
      // Arrange
      final factory = HexaSortFactory(levelOf());

      // Act
      final first = factory.createSession(seed, gameStart).current().state;
      final second = factory.createSession(seed, gameStart).current().state;

      // Assert
      expect(first.next, second.next);
    });

    // APP-05 sort_factory #06
    test(
      'should_offer_the_following_stacks_in_the_same_order_when_seed_is_same',
      () {
        // Arrange
        final factory = HexaSortFactory(levelOf(radius: 3));
        final first = factory.createSession(seed, gameStart);
        final second = factory.createSession(seed, gameStart);
        List<ColorStack> offersWhilePlaying(
          GameSession<ColorStack, PlaceStack, SortState> session,
        ) {
          final offers = <ColorStack>[];
          for (var i = 0; i < 6; i++) {
            final state = session.current().state;
            offers.add(state.next);
            playOn(session, firstFreeCell(state), afterStart(i + 1));
          }
          return offers;
        }

        // Act
        final firstOffers = offersWhilePlaying(first);
        final secondOffers = offersWhilePlaying(second);

        // Assert
        expect(firstOffers, secondOffers);
      },
    );
  });

  group('end of the game', () {
    // APP-05 sort_factory #07
    test('should_win_and_record_the_result_when_the_last_goal_is_met', () {
      // Arrange
      final level = levelOf();
      final session = HexaSortFactory(level).restoreSession(
        seed,
        inProgress(oneMoveFromTheGoal(level)),
        Duration.zero,
      );
      resumeAt(session, afterStart(1));

      // Act
      final turn = playOn(
        session,
        const PlaceStack(HexCoord.origin),
        afterStart(2),
      );

      // Assert
      final result = valueOf(session.result());
      expect(turn.snapshot.outcome, GameOutcome.victory);
      expect(namesOf(turn.events), [
        'stack-merged',
        'stack-completed',
        'game-over',
      ]);
      expect(result.outcome, GameOutcome.victory);
      expect(result.gameId, HexaSortFactory.id);
      expect(result.levelId, const Optional.of(levelId));
      expect(result.score, const Score(2 + 50));
      expect(result.stars.isPresent, isFalse);
    });

    // APP-05 sort_factory #08
    test('should_score_with_the_configured_policy_when_one_is_given', () {
      // Arrange
      final level = levelOf();
      final factory = HexaSortFactory(
        level,
        scoring: const SortScoring(pointsPerChip: 2, pointsPerStack: 100),
      );
      final session = factory.restoreSession(
        seed,
        inProgress(oneMoveFromTheGoal(level)),
        Duration.zero,
      );
      resumeAt(session, afterStart(1));

      // Act
      final turn = playOn(
        session,
        const PlaceStack(HexCoord.origin),
        afterStart(2),
      );

      // Assert
      expect(turn.snapshot.score, const Score(2 * 2 + 100));
    });

    // APP-05 sort_factory #09
    test('should_lose_and_record_the_result_when_the_board_is_full', () {
      // Arrange: the ring around the centre alternates red and blue
      final level = levelOf(radius: 1);
      final state = SortState(
        boardWith(HexagonShape(1), {
          const HexCoord(1, 0): ColorStack.of(red, 1),
          const HexCoord(0, 1): ColorStack.of(blue, 1),
          const HexCoord(-1, 1): ColorStack.of(red, 1),
          const HexCoord(-1, 0): ColorStack.of(blue, 1),
          const HexCoord(0, -1): ColorStack.of(red, 1),
          const HexCoord(1, -1): ColorStack.of(blue, 1),
        }),
        next: ColorStack.of(green, 2),
        goalsDone: 0,
        goalsTarget: 1,
      );
      final session = HexaSortFactory(level)
          .restoreSession(seed, inProgress(state), Duration.zero);
      resumeAt(session, afterStart(1));

      // Act
      final turn = playOn(
        session,
        const PlaceStack(HexCoord.origin),
        afterStart(2),
      );

      // Assert
      final result = valueOf(session.result());
      expect(turn.snapshot.outcome, GameOutcome.defeat);
      expect(result.outcome, GameOutcome.defeat);
      expect(result.levelId, const Optional.of(levelId));
    });

    // APP-05 sort_factory #10
    test('should_win_with_the_score_of_every_turn_when_a_seeded_game_meets_its_goals', () {
      // Arrange
      final session = HexaSortFactory(levelOf(radius: 1, goals: 5))
          .createSession(seed, gameStart);
      var points = 0;

      // Act
      for (var i = 0; i < 500 && !session.result().isPresent; i++) {
        final turn = playOn(
          session,
          firstFreeCell(session.current().state),
          afterStart(i + 1),
        );
        points += turn.events.whereType<StackMerged>().fold(
          0,
          (sum, e) => sum + e.count,
        );
        points += 50 * turn.events.whereType<StackCompleted>().length;
      }

      // Assert
      final result = valueOf(session.result());
      expect(result.outcome, GameOutcome.victory);
      expect(session.current().state.goalsDone, 5);
      expect(result.score, Score(points));
      expect(session.current().score, result.score);
    });

    // APP-05 sort_factory #11
    test('should_refuse_moves_when_the_game_is_over', () {
      // Arrange
      final level = levelOf();
      final session = HexaSortFactory(level).restoreSession(
        seed,
        inProgress(oneMoveFromTheGoal(level)),
        Duration.zero,
      );
      resumeAt(session, afterStart(1));
      playOn(session, const PlaceStack(HexCoord.origin), afterStart(2));

      // Act
      final reason = refusedWith(
        session.play(const PlaceStack(HexCoord(-2, 0)), afterStart(3)),
      );

      // Assert
      expect(reason.code, 'game-finished');
    });
  });
}
