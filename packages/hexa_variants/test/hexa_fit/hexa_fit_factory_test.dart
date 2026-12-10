import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';
import '../support/support.dart';

void main() {
  const turnClockwise = RotateFitPiece(domino, RotationDirection.clockwise);

  group('identity and configuration', () {
    // APP-05 fit_factory #01
    test('should_report_hexa_fit_and_the_level_when_asked', () {
      // Arrange
      final factory = HexaFitFactory(fitLevel());

      // Act
      final id = factory.gameId();
      final level = factory.levelId();

      // Assert
      expect(id, const GameId('hexa-fit'));
      expect(HexaFitFactory.id, id);
      expect(level, const Optional.of(LevelId('hexa-fit-1')));
    });

    // APP-05 fit_factory #02
    test('should_offer_undo_redo_and_a_timer_when_playing_fit', () {
      // Arrange
      final session = fitSession();

      // Act
      final undo = session.undoable();
      final redo = session.redoable();
      final timer = session.timed();

      // Assert
      expect(undo.isPresent, isTrue);
      expect(redo.isPresent, isTrue);
      expect(timer.isPresent, isTrue);
    });

    // APP-05 fit_factory #03
    test(
      'should_start_with_the_figure_empty_and_every_piece_off_when_game_begins',
      () {
        // Arrange
        final level = fitLevel();

        // Act
        final state = fitSession().current().state;

        // Assert
        expect(cellCount(state.board()), 5);
        expect(cellsOf(state.board()), isEmpty);
        expect(state.pieces, level.pieces);
        expect(fitSession().current().score, Score.zero);
      },
    );

    // APP-05 fit_factory #04
    test('should_start_the_same_game_when_the_seed_differs', () {
      // Arrange
      final first = fitSession(seed: 1);
      final second = fitSession(seed: 999);

      // Act
      final firstState = first.current().state;
      final secondState = second.current().state;

      // Assert
      expect(firstState.pieces, secondState.pieces);
      expect(cellsOf(firstState.board()), cellsOf(secondState.board()));
    });
  });

  group('undo and redo', () {
    // APP-05 fit_factory #05
    test('should_take_the_piece_off_again_when_the_placement_is_undone', () {
      // Arrange
      final session = fitSession();
      final undo = valueOf(session.undoable());
      playOn(session, placeTriple, afterStart(1));

      // Act
      final result = undo.undo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(cellsOf(session.current().state.board()), isEmpty);
      expect(session.current().undos, 1);
      expect(undo.canUndo(), isFalse);
    });

    // APP-05 fit_factory #06
    test('should_place_the_piece_again_when_the_undo_is_redone', () {
      // Arrange
      final session = fitSession();
      final undo = valueOf(session.undoable());
      final redo = valueOf(session.redoable());
      playOn(session, placeTriple, afterStart(1));
      expect(undo.undo().isSuccess, isTrue);

      // Act
      final result = redo.redo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(session.current().state.isPlaced(triple), isTrue);
      expect(redo.canRedo(), isFalse);
      expect(undo.canUndo(), isTrue);
    });

    // APP-05 fit_factory #07
    test('should_undo_every_move_when_there_is_no_limit', () {
      // Arrange
      final session = fitSession();
      final undo = valueOf(session.undoable());
      for (var i = 0; i < 12; i++) {
        playOn(session, turnClockwise, afterStart(i + 1));
      }

      // Act
      var undone = 0;
      while (undo.canUndo()) {
        expect(undo.undo().isSuccess, isTrue);
        undone++;
      }

      // Assert
      expect(undone, 12);
      expect(session.current().undos, 12);
    });

    // APP-05 fit_factory #08
    test('should_turn_the_piece_back_when_a_rotation_is_undone', () {
      // Arrange
      final session = fitSession();
      final original = session.current().state.pieces;
      playOn(session, turnClockwise, afterStart(1));

      // Act
      final result = valueOf(session.undoable()).undo();

      // Assert
      expect(result.isSuccess, isTrue);
      expect(session.current().state.pieces, original);
    });

    // APP-05 fit_factory #09
    test('should_refuse_when_there_is_nothing_to_undo_or_redo', () {
      // Arrange
      final session = fitSession();

      // Act
      final undo = refusedWith(valueOf(session.undoable()).undo());
      final redo = refusedWith(valueOf(session.redoable()).redo());

      // Assert
      expect(undo, GameSession.nothingToUndo);
      expect(redo, GameSession.nothingToRedo);
    });

    // APP-05 fit_factory #10
    test('should_forget_the_undone_moves_when_a_new_move_is_played', () {
      // Arrange
      final session = fitSession();
      final redo = valueOf(session.redoable());
      playOn(session, placeTriple, afterStart(1));
      expect(valueOf(session.undoable()).undo().isSuccess, isTrue);
      expect(redo.canRedo(), isTrue);

      // Act
      playOn(session, placeDomino, afterStart(2));

      // Assert
      expect(redo.canRedo(), isFalse);
    });
  });

  group('timer', () {
    // APP-05 fit_factory #11
    test('should_count_the_time_played_when_asked', () {
      // Arrange
      final session = fitSession();
      final timer = valueOf(session.timed());

      // Act
      final elapsed = timer.elapsed(afterStart(42));

      // Assert
      expect(elapsed, const Duration(seconds: 42));
    });

    // APP-05 fit_factory #12
    test('should_stop_the_timer_when_the_game_is_paused', () {
      // Arrange
      final session = fitSession();
      final timer = valueOf(session.timed());
      expect(session.pause(afterStart(10)).isSuccess, isTrue);

      // Act
      final whilePaused = timer.elapsed(afterStart(100));
      expect(session.resume(afterStart(100)).isSuccess, isTrue);
      final afterResume = timer.elapsed(afterStart(105));

      // Assert
      expect(whilePaused, const Duration(seconds: 10));
      expect(afterResume, const Duration(seconds: 15));
    });
  });

  group('end of the game', () {
    // APP-05 fit_factory #13
    test('should_win_and_record_the_result_when_the_figure_is_covered', () {
      // Arrange
      final session = fitSession();
      playOn(session, placeTriple, afterStart(1));

      // Act
      final turn = playOn(session, placeDomino, afterStart(20));

      // Assert
      final result = valueOf(session.result());
      expect(turn.snapshot.outcome, GameOutcome.victory);
      expect(namesOf(turn.events), ['fit-piece-placed', 'game-over']);
      expect(result.outcome, GameOutcome.victory);
      expect(result.gameId, HexaFitFactory.id);
      expect(result.levelId, const Optional.of(LevelId('hexa-fit-1')));
      // 2 of 10 moves and 20 of 60 seconds: (500 + 320) + (500 + 266)
      expect(result.score, const Score(1000 + 500 + 320 + 500 + 266));
      expect(result.stars, const Optional.of(3));
    });

    // APP-05 fit_factory #14
    test('should_refuse_moves_undo_and_redo_when_the_game_is_over', () {
      // Arrange
      final session = fitSession();
      playOn(session, placeTriple, afterStart(1));
      playOn(session, placeDomino, afterStart(2));

      // Act
      final move = refusedWith(session.play(turnClockwise, afterStart(3)));
      final undo = refusedWith(valueOf(session.undoable()).undo());
      final redo = refusedWith(valueOf(session.redoable()).redo());

      // Assert
      expect(move.code, 'game-finished');
      expect(undo.code, 'game-finished');
      expect(redo.code, 'game-finished');
      expect(valueOf(session.undoable()).canUndo(), isFalse);
    });

    // APP-05 fit_factory #15
    test('should_never_lose_when_moves_and_time_run_out', () {
      // Arrange
      final session = fitSession();

      // Act: far past the limits of 10 moves and 60 seconds
      for (var i = 0; i < 40; i++) {
        playOn(session, turnClockwise, afterStart(100 + i));
      }

      // Assert
      expect(session.current().outcome, GameOutcome.inProgress);
      expect(session.result().isPresent, isFalse);
    });

    // APP-05 fit_factory #16
    test('should_finish_with_only_the_finishing_points_when_limits_are_far_exceeded', () {
      // Arrange
      final session = fitSession();
      for (var i = 0; i < 20; i++) {
        playOn(session, turnClockwise, afterStart(100 + i));
        playOn(
          session,
          const RotateFitPiece(domino, RotationDirection.counterclockwise),
          afterStart(100 + i),
        );
      }
      playOn(session, placeTriple, afterStart(200));

      // Act
      playOn(session, placeDomino, afterStart(201));

      // Assert
      final result = valueOf(session.result());
      expect(result.score, const Score(1000));
      expect(result.stars, const Optional.of(1));
    });
  });

  group('continue game', () {
    // APP-05 fit_factory #17
    test(
      'should_restore_paused_and_refuse_moves_when_the_game_is_continued',
      () {
        // Arrange
        final original = fitSession();
        playOn(original, placeTriple, afterStart(10));
        final restored = HexaFitFactory(fitLevel())
            .restoreSession(1, original.current(), const Duration(seconds: 20));

        // Act
        final reason = refusedWith(restored.play(placeDomino, afterStart(30)));

        // Assert
        expect(restored.isPaused(), isTrue);
        expect(reason.code, 'game-paused');
      },
    );

    // APP-05 fit_factory #18
    test('should_keep_moves_and_time_when_the_game_is_continued', () {
      // Arrange: one move and 20 seconds before the game was closed
      final original = fitSession();
      playOn(original, placeTriple, afterStart(10));
      final restored = HexaFitFactory(fitLevel())
          .restoreSession(1, original.current(), const Duration(seconds: 20));
      resumeAt(restored, afterStart(1000));

      // Act: ten seconds after resuming
      playOn(restored, placeDomino, afterStart(1010));

      // Assert: 2 moves and 30 seconds
      final result = valueOf(restored.result());
      expect(result.score, const Score(1000 + 500 + 320 + 500 + 200));
    });

    // APP-05 fit_factory #19
    test('should_not_restore_the_undo_history_when_the_game_is_continued', () {
      // Arrange
      final original = fitSession();
      playOn(original, placeTriple, afterStart(10));
      final restored = HexaFitFactory(fitLevel())
          .restoreSession(1, original.current(), const Duration(seconds: 20));
      resumeAt(restored, afterStart(1000));

      // Act
      final undo = valueOf(restored.undoable());

      // Assert
      expect(undo.canUndo(), isFalse);
      expect(restored.current().state.isPlaced(triple), isTrue);
    });
  });
}
