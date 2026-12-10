import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';
import '../support/pickers.dart';
import '../support/support.dart';

/// The same promises, checked on every variant's factory: it is the evidence
/// that one factory can stand in for another (Liskov). A fifth variant adds
/// one call to [main].
void main() {
  runContract(
    name: 'Hexa Lines',
    gameId: const GameId('hexa-lines'),
    factory: () => HexaLinesFactory(),
    nextMove: firstLegalPlacement,
  );

  runContract(
    name: 'Hexa Merge',
    gameId: const GameId('hexa-merge'),
    factory: () => const HexaMergeFactory(),
    nextMove: firstLegalSlide,
  );

  runContract(
    name: 'Hexa Sort',
    gameId: const GameId('hexa-sort'),
    factory: () {
      final level = SortLevelBuilder(const LevelId('hexa-sort-9'))
          .withGoals(2)
          .withColors(const [TileColor.red, TileColor.blue, TileColor.green])
          .build();
      return switch (level) {
        Success(:final value) => HexaSortFactory(value),
        Failure(:final error) => fail('Invalid level: ${error.message}'),
      };
    },
    nextMove: firstFreeCell,
  );

  runContract(
    name: 'Hexa Fit',
    gameId: const GameId('hexa-fit'),
    factory: () => HexaFitFactory(fitLevel()),
    nextMove: nextFitPlacement,
    // The test level is won in two moves
    movesBeforeContinuing: 1,
  );
}

/// What a session shows after each move: points, moves and every cell.
String traceOf<C extends Object, M, S extends IGameState<C>>(
  GameSession<C, M, S> session,
) {
  final current = session.current();
  return '${current.score.points}/${current.moves}/'
      '${current.outcome.name}/${cellsOf(current.state.board())}';
}

void
runContract<C extends Object, M, S extends IGameState<C>, P extends Object>({
  required String name,
  required GameId gameId,
  required GameVariantFactory<C, M, S, P> Function() factory,
  required M Function(S state) nextMove,
  int movesBeforeContinuing = 3,
}) {
  const seed = 2026;

  /// Plays up to [count] moves, one after the other, and answers what the
  /// session showed after each one.
  List<String> playUpTo(GameSession<C, M, S> session, int count) {
    final trace = <String>[];
    for (var i = 0; i < count; i++) {
      if (session.current().outcome != GameOutcome.inProgress) {
        break;
      }
      playOn(session, nextMove(session.current().state), afterStart(i + 1));
      trace.add(traceOf(session));
    }
    return trace;
  }

  group('$name factory contract', () {
    // APP-04 shared #01
    test('should_report_its_game_id_when_asked', () {
      // Arrange
      final built = factory();

      // Act
      final id = built.gameId();

      // Assert
      expect(id, gameId);
    });

    // APP-04 shared #02
    test('should_start_in_progress_with_no_points_when_session_is_created', () {
      // Arrange
      final built = factory();

      // Act
      final session = built.createSession(seed, gameStart);

      // Assert
      final start = session.current();
      expect(start.outcome, GameOutcome.inProgress);
      expect(start.score, Score.zero);
      expect(start.moves, 0);
      expect(start.undos, 0);
      expect(session.isPaused(), isFalse);
      expect(session.result().isPresent, isFalse);
    });

    // APP-04 shared #03
    test('should_create_independent_sessions_when_called_twice', () {
      // Arrange
      final built = factory();
      final first = built.createSession(seed, gameStart);
      final second = built.createSession(seed, gameStart);
      final untouched = traceOf(second);

      // Act
      playUpTo(first, 1);

      // Assert
      expect(traceOf(second), untouched);
      expect(traceOf(first), isNot(untouched));
    });

    // APP-04 shared #04
    test('should_replay_identically_when_seed_and_moves_are_the_same', () {
      // Arrange
      final built = factory();
      final first = built.createSession(seed, gameStart);
      final second = built.createSession(seed, gameStart);

      // Act
      final firstTrace = playUpTo(first, 8);
      final secondTrace = playUpTo(second, 8);

      // Assert
      expect(traceOf(second), traceOf(first));
      expect(secondTrace, firstTrace);
      expect(firstTrace, isNotEmpty);
    });

    // APP-04 shared #05
    test('should_restore_same_state_when_restored_from_its_own_snapshot', () {
      // Arrange
      final built = factory();
      final original = built.createSession(seed, gameStart);
      playUpTo(original, movesBeforeContinuing);

      // Act
      final restored = built.restoreSession(
        original.seedToContinue(),
        original.current(),
        const Duration(seconds: 30),
      );

      // Assert
      expect(traceOf(restored), traceOf(original));
      expect(restored.isPaused(), isTrue);
      expect(restored.seedToContinue(), original.seedToContinue());
      expect(restored.result().isPresent, isFalse);
    });

    // APP-04 shared #06
    test('should_play_the_same_next_turn_when_a_restored_game_continues', () {
      // Arrange: the original keeps playing, the restored game starts paused.
      // Each move of the script takes one second, so the restored game has
      // played as many seconds as moves.
      final built = factory();
      final original = built.createSession(seed, gameStart);
      playUpTo(original, movesBeforeContinuing);
      final restored = built.restoreSession(
        original.seedToContinue(),
        original.current(),
        Duration(seconds: movesBeforeContinuing),
      );
      resumeAt(restored, afterStart(100));

      // Act
      final originalTurn = playOn(
        original,
        nextMove(original.current().state),
        afterStart(movesBeforeContinuing + 1),
      );
      final restoredTurn = playOn(
        restored,
        nextMove(restored.current().state),
        afterStart(101),
      );

      // Assert
      expect(namesOf(restoredTurn.events), namesOf(originalTurn.events));
      expect(
        restoredTurn.snapshot.score.points,
        originalTurn.snapshot.score.points,
      );
      expect(
        cellsOf(restoredTurn.snapshot.state.board()),
        cellsOf(originalTurn.snapshot.state.board()),
      );
      expect(restored.seedToContinue(), original.seedToContinue());
    });

    // APP-04 shared #07
    test('should_refuse_to_restore_when_the_snapshot_is_already_over', () {
      // Arrange
      final built = factory();
      final session = built.createSession(seed, gameStart);
      final open = session.current();
      final over = GameSnapshot<S>(
        state: open.state,
        score: open.score,
        outcome: GameOutcome.defeat,
        moves: open.moves,
        undos: open.undos,
      );

      // Act
      void restore() => built.restoreSession(seed, over, Duration.zero);

      // Assert
      expect(restore, throwsArgumentError);
    });
  });
}
