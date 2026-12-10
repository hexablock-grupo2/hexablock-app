import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  group('GetActiveGameUseCase', () {
    test('should_answer_empty_when_no_game_is_saved', () async {
      // Arrange
      final rig = PebbleRig();

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      expect(
        valueOf(result),
        const Optional<ActiveGameResponse<PebbleState>>.empty(),
      );
    });

    test('should_answer_the_saved_game_when_one_exists', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      final response = switch (valueOf(result)) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an active game.'),
      };
      expect(response.snapshot.moves, 1);
      expect(response.snapshot.score.points, 10);
      expect(response.paused, isFalse);
    });

    test('should_answer_paused_when_the_saved_game_was_restored', () async {
      // Arrange
      final rig = PebbleRig();
      rig.sessions.active = Optional.of(
        rig.factory.restoreSession(
          7,
          rig.factory.createSession(7, rig.start).current(),
          const Duration(seconds: 4),
        ),
      );

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      final response = switch (valueOf(result)) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an active game.'),
      };
      expect(response.paused, isTrue);
    });

    test(
      'should_fail_with_repository_error_when_saved_game_is_unreadable',
      () async {
        // Arrange
        final rig = PebbleRig();
        const unreadable = AppError('unreadable-data', 'Broken.');
        rig.sessions.findFailure = unreadable;

        // Act
        final result = await rig.getActiveGame.execute(const GetActiveGame());

        // Assert
        expect(errorOf(result), unreadable);
      },
    );

    test('should_answer_the_level_when_a_saved_level_game_exists', () async {
      // Arrange
      final rig = PebbleRig(
        factory: const PebbleFactory(level: Optional.of(LevelId('pebble-02'))),
      )..withSavedGame();

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      final response = switch (valueOf(result)) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an active game.'),
      };
      expect(response.levelId, const Optional.of(LevelId('pebble-02')));
    });

    test('should_answer_no_level_when_a_saved_endless_game_exists', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      final response = switch (valueOf(result)) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an active game.'),
      };
      expect(response.levelId.isPresent, isFalse);
    });

    test('should_not_change_the_saved_game_when_it_is_read', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.journal, isEmpty);
    });
  });
}
