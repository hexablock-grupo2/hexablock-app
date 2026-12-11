import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  group('UndoMoveUseCase', () {
    test('should_fail_with_no_active_game_when_nothing_is_saved', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1));

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });

    test('should_fail_with_unavailable_when_variant_has_no_undo', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(errorOf(result), UndoMoveUseCase.unavailable);
      expect(rig.sessions.session.current().moves, 1);
    });

    test('should_fail_with_nothing_to_undo_when_no_move_was_played', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
        ..withSavedGame();

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(errorOf(result).code, 'nothing-to-undo');
      expect(rig.journal, isEmpty);
    });

    test('should_go_back_and_save_when_a_move_is_undone', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
        ..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      final response = valueOf(result);
      expect(response.snapshot.score, Score.zero);
      expect(response.snapshot.undos, 1);
      expect(response.canUndo, isFalse);
      expect(rig.journal, ['save']);
    });

    test('should_answer_no_events_when_a_move_is_undone', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
        ..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(valueOf(result).events, isEmpty);
    });

    test(
      'should_offer_redo_when_a_move_is_undone_in_a_variant_with_redo',
      () async {
        // Arrange
        final rig = PebbleRig(
          factory: const PebbleFactory(undoUses: 2, redo: true),
        )..withSavedGame();
        rig.play([PebbleRig.first]);

        // Act
        final result = await rig.undoMove.execute(const UndoMove());

        // Assert
        final response = valueOf(result);
        expect(response.canRedo, isTrue);
        expect(response.canUndo, isFalse);
      },
    );

    test('should_fail_with_no_undos_left_when_limit_is_spent', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
        ..withSavedGame();
      rig.play([PebbleRig.first]);
      await mustSucceed(rig.undoMove.execute(const UndoMove()));
      rig.play([PebbleRig.second]);

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(errorOf(result).code, 'no-undos-left');
    });

    test('should_answer_played_time_from_clock_when_undone', () async {
      // Arrange
      final rig = PebbleRig(
        factory: const PebbleFactory(undoUses: 1, timed: true),
      )..withSavedGame();
      rig.play([PebbleRig.first]);
      rig.clock.advance(const Duration(seconds: 5));

      // Act
      final result = await rig.undoMove.execute(const UndoMove());

      // Assert
      expect(
        valueOf(result).playedTime,
        const Optional.of(Duration(seconds: 5)),
      );
    });

    test(
      'should_fail_with_game_paused_when_undoing_in_a_paused_game',
      () async {
        // Arrange
        final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
          ..withSavedGame();
        rig.play([PebbleRig.first]);
        requireSuccess(rig.sessions.session.pause(rig.clock.now()));

        // Act
        final result = await rig.undoMove.execute(const UndoMove());

        // Assert
        expect(errorOf(result).code, 'game-paused');
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_undone_game_cannot_be_saved',
      () async {
        // Arrange
        final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
          ..withSavedGame();
        rig.play([PebbleRig.first]);
        rig.sessions.saveFailure = storageDown;

        // Act
        final result = await rig.undoMove.execute(const UndoMove());

        // Assert
        expect(errorOf(result), storageDown);
      },
    );
  });

  group('RedoMoveUseCase', () {
    const withRedo = PebbleFactory(undoUses: 2, redo: true);

    test('should_fail_with_no_active_game_when_nothing_is_saved', () async {
      // Arrange
      final rig = PebbleRig(factory: withRedo);

      // Act
      final result = await rig.redoMove.execute(const RedoMove());

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });

    test('should_fail_with_unavailable_when_variant_has_no_redo', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(undoUses: 1))
        ..withSavedGame();

      // Act
      final result = await rig.redoMove.execute(const RedoMove());

      // Assert
      expect(errorOf(result), RedoMoveUseCase.unavailable);
    });

    test('should_fail_with_nothing_to_redo_when_no_move_was_undone', () async {
      // Arrange
      final rig = PebbleRig(factory: withRedo)..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.redoMove.execute(const RedoMove());

      // Assert
      expect(errorOf(result).code, 'nothing-to-redo');
    });

    test(
      'should_play_the_move_again_and_save_when_an_undone_move_is_redone',
      () async {
        // Arrange
        final rig = PebbleRig(factory: withRedo)..withSavedGame();
        rig.play([PebbleRig.first]);
        await mustSucceed(rig.undoMove.execute(const UndoMove()));
        rig.journal.clear();

        // Act
        final result = await rig.redoMove.execute(const RedoMove());

        // Assert
        final response = valueOf(result);
        expect(response.snapshot.score, const Score(10));
        expect(response.snapshot.moves, 3);
        expect(response.canRedo, isFalse);
        expect(rig.journal, ['save']);
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_redone_game_cannot_be_saved',
      () async {
        // Arrange
        final rig = PebbleRig(factory: withRedo)..withSavedGame();
        rig.play([PebbleRig.first]);
        await mustSucceed(rig.undoMove.execute(const UndoMove()));
        rig.sessions.saveFailure = storageDown;

        // Act
        final result = await rig.redoMove.execute(const RedoMove());

        // Assert
        expect(errorOf(result), storageDown);
      },
    );
  });
}
