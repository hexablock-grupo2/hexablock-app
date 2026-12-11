import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  const unreadable = AppError('unreadable-data', 'The saved data is broken.');

  group('ApplyMoveUseCase', () {
    test('should_fail_with_no_active_game_when_nothing_is_saved', () async {
      // Arrange
      final rig = PebbleRig();

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.first),
      );

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });

    test(
      'should_fail_with_repository_error_when_saved_game_is_unreadable',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.sessions.findFailure = unreadable;

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.first),
        );

        // Assert
        expect(errorOf(result), unreadable);
      },
    );

    test(
      'should_fail_with_rejection_code_when_rules_reject_the_move',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.play([PebbleRig.first]);

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.first),
        );

        // Assert
        expect(errorOf(result).code, 'cell-taken');
        expect(rig.sessions.session.current().moves, 1);
        expect(rig.journal, isEmpty);
      },
    );

    test(
      'should_fail_with_rejection_code_when_cell_is_outside_the_board',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleMove(HexCoord(5, 5))),
        );

        // Assert
        expect(errorOf(result).code, 'outside-board');
      },
    );

    test('should_fail_with_game_paused_when_saved_game_is_paused', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      requireSuccess(rig.sessions.session.pause(rig.clock.now()));

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.first),
      );

      // Assert
      expect(errorOf(result).code, 'game-paused');
      expect(rig.sessions.session.current().moves, 0);
    });

    test('should_save_game_when_move_does_not_end_it', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.first),
      );

      // Assert
      final response = valueOf(result);
      expect(response.snapshot.moves, 1);
      expect(response.snapshot.score, const Score(10));
      expect(response.snapshot.outcome, GameOutcome.inProgress);
      expect(response.result, const Optional<GameResult>.empty());
      expect(rig.journal, ['save']);
      expect(rig.progress.saved, isEmpty);
    });

    test('should_answer_the_events_when_a_move_is_played', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(
        [for (final event in valueOf(result).events) event.name()],
        ['pebble-placed', 'game-over'],
      );
    });

    test(
      'should_record_progress_then_delete_saved_game_when_move_ends_the_game',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.play([PebbleRig.first, PebbleRig.second]);

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.third),
        );

        // Assert
        final response = valueOf(result);
        expect(response.snapshot.outcome, GameOutcome.victory);
        expect(response.result.isPresent, isTrue);
        expect(rig.journal, ['record', 'delete']);
        expect(rig.sessions.active.isPresent, isFalse);
        expect(
          rig.progress.saved[PebbleFactory.id]!.bestScore,
          const Optional.of(Score(30)),
        );
      },
    );

    test('should_record_score_when_game_ends_in_defeat', () async {
      // Arrange
      final rig = PebbleRig(
        factory: const PebbleFactory(
          goal: 2,
          outcomeAtGoal: GameOutcome.defeat,
        ),
      )..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.second),
      );

      // Assert
      expect(valueOf(result).snapshot.outcome, GameOutcome.defeat);
      expect(
        rig.progress.saved[PebbleFactory.id]!.bestScore,
        const Optional.of(Score(20)),
      );
    });

    test('should_keep_best_score_when_a_worse_game_ends', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.progress.saved[PebbleFactory.id] = PlayerProgress.empty(
        PebbleFactory.id,
      ).withBestScore(const Score(500));
      rig.play([PebbleRig.first, PebbleRig.second]);

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(
        rig.progress.saved[PebbleFactory.id]!.bestScore,
        const Optional.of(Score(500)),
      );
    });

    test('should_complete_level_with_stars_when_level_game_is_won', () async {
      // Arrange
      const level = LevelId('level-1');
      final rig = PebbleRig(
        factory: const PebbleFactory(level: Optional.of(level), stars: true),
        model: const LevelsProgressModel.withStars(),
      )..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      final achieved = rig.progress.saved[PebbleFactory.id]!.levelProgress(
        level,
      );
      expect(
        achieved,
        const Optional.of(
          LevelProgress(
            completed: true,
            best: Optional.of(Score(30)),
            stars: 3,
          ),
        ),
      );
    });

    test('should_keep_saved_game_when_recording_fails', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);
      rig.progress.saveFailure = storageDown;

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(errorOf(result), storageDown);
      expect(rig.sessions.active.isPresent, isTrue);
      expect(rig.journal, isNot(contains('delete')));
    });

    test('should_keep_saved_game_when_progress_is_unreadable', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);
      rig.progress.loadFailure = unreadable;

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(errorOf(result), unreadable);
      expect(rig.sessions.active.isPresent, isTrue);
      expect(rig.progress.saved, isEmpty);
    });

    test(
      'should_record_result_when_same_move_is_sent_after_a_failed_recording',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.play([PebbleRig.first, PebbleRig.second]);
        rig.progress.saveFailure = storageDown;
        await mustFail(rig.applyMove.execute(const ApplyMove(PebbleRig.third)));
        rig.progress.saveFailure = null;

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.third),
        );

        // Assert
        final response = valueOf(result);
        expect(response.snapshot.moves, 3);
        expect(response.result.isPresent, isTrue);
        expect(rig.journal, ['record', 'delete']);
        expect(rig.sessions.active.isPresent, isFalse);
        expect(
          rig.progress.saved[PebbleFactory.id]!.bestScore,
          const Optional.of(Score(30)),
        );
      },
    );

    test('should_answer_no_events_when_only_the_save_is_retried', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);
      rig.progress.saveFailure = storageDown;
      await mustFail(rig.applyMove.execute(const ApplyMove(PebbleRig.third)));
      rig.progress.saveFailure = null;

      // Act
      final result = await rig.applyMove.execute(
        const ApplyMove(PebbleRig.third),
      );

      // Assert
      expect(valueOf(result).events, isEmpty);
    });

    test(
      'should_record_again_without_changing_best_when_delete_failed',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.play([PebbleRig.first, PebbleRig.second]);
        rig.sessions.deleteFailure = storageDown;
        await mustFail(rig.applyMove.execute(const ApplyMove(PebbleRig.third)));
        rig.sessions.deleteFailure = null;

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.third),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sessions.active.isPresent, isFalse);
        expect(
          rig.progress.saved[PebbleFactory.id]!.bestScore,
          const Optional.of(Score(30)),
        );
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_game_cannot_be_saved',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.sessions.saveFailure = storageDown;

        // Act
        final result = await rig.applyMove.execute(
          const ApplyMove(PebbleRig.first),
        );

        // Assert
        expect(errorOf(result), storageDown);
      },
    );
  });
}
