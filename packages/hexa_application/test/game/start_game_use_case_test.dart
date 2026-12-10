import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  group('StartGameUseCase', () {
    test('should_save_new_game_when_started', () async {
      // Arrange
      final rig = PebbleRig();

      // Act
      final result = await rig.startGame.execute(
        const StartGame(Optional.empty()),
      );

      // Assert
      final response = valueOf(result);
      expect(response.snapshot.moves, 0);
      expect(response.snapshot.score, Score.zero);
      expect(response.snapshot.outcome, GameOutcome.inProgress);
      expect(response.paused, isFalse);
      expect(response.result, const Optional<GameResult>.empty());
      expect(rig.sessions.active.isPresent, isTrue);
      expect(rig.journal, ['save']);
    });

    test('should_start_same_game_when_clock_gives_same_seed', () async {
      // Arrange
      final first = PebbleRig();
      final second = PebbleRig();

      // Act
      final a = await first.startGame.execute(
        const StartGame(Optional.empty()),
      );
      final b = await second.startGame.execute(
        const StartGame(Optional.empty()),
      );

      // Assert
      expect(a.isSuccess && b.isSuccess, isTrue);
      expect(
        first.sessions.session.seedToContinue(),
        second.sessions.session.seedToContinue(),
      );
    });

    test('should_start_another_game_when_clock_gives_another_seed', () async {
      // Arrange
      final first = PebbleRig();
      final second = PebbleRig();
      second.clock.advance(const Duration(seconds: 1));

      // Act
      final a = await first.startGame.execute(
        const StartGame(Optional.empty()),
      );
      final b = await second.startGame.execute(
        const StartGame(Optional.empty()),
      );

      // Assert
      expect(a.isSuccess && b.isSuccess, isTrue);
      expect(
        first.sessions.session.seedToContinue(),
        isNot(second.sessions.session.seedToContinue()),
      );
    });

    test('should_replace_saved_game_when_a_game_was_already_saved', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second]);
      final old = rig.sessions.session;

      // Act
      final result = await rig.startGame.execute(
        const StartGame(Optional.empty()),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sessions.session, isNot(same(old)));
      expect(rig.sessions.session.current().moves, 0);
    });

    test('should_ask_factory_for_the_level_when_a_level_is_started', () async {
      // Arrange
      final rig = PebbleRig();
      const level = LevelId('level-3');

      // Act
      final result = await rig.startGame.execute(
        const StartGame(Optional.of(level)),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.factories.lastLevel, const Optional.of(level));
    });

    test(
      'should_fail_with_storage_unavailable_when_game_cannot_be_saved',
      () async {
        // Arrange
        final rig = PebbleRig();
        rig.sessions.saveFailure = storageDown;

        // Act
        final result = await rig.startGame.execute(
          const StartGame(Optional.empty()),
        );

        // Assert
        expect(errorOf(result), storageDown);
        expect(rig.sessions.active.isPresent, isFalse);
      },
    );

    test('should_fail_when_factory_provider_has_no_such_level', () async {
      // Arrange
      final rig = PebbleRig();
      const missing = AppError('level-not-found', 'No such level.');
      rig.factories.failure = missing;

      // Act
      final result = await rig.startGame.execute(
        const StartGame(Optional.of(LevelId('level-99'))),
      );

      // Assert
      expect(errorOf(result), missing);
      expect(rig.journal, isEmpty);
    });

    test('should_answer_played_time_when_variant_has_stopwatch', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(timed: true));

      // Act
      final result = await rig.startGame.execute(
        const StartGame(Optional.empty()),
      );

      // Assert
      expect(valueOf(result).playedTime, const Optional.of(Duration.zero));
    });

    test(
      'should_answer_no_played_time_when_variant_has_no_stopwatch',
      () async {
        // Arrange
        final rig = PebbleRig();

        // Act
        final result = await rig.startGame.execute(
          const StartGame(Optional.empty()),
        );

        // Assert
        final response = valueOf(result);
        expect(response.playedTime, const Optional<Duration>.empty());
        expect(response.canUndo, isFalse);
        expect(response.canRedo, isFalse);
      },
    );
  });
}
