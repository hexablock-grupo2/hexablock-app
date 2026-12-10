import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  group('SetPausedUseCase', () {
    test('should_fail_with_no_active_game_when_nothing_is_saved', () async {
      // Arrange
      final rig = PebbleRig();

      // Act
      final result = await rig.setPaused.execute(const SetPaused(true));

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });

    test('should_save_paused_game_when_paused', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.setPaused.execute(const SetPaused(true));

      // Assert
      expect(valueOf(result).paused, isTrue);
      expect(rig.sessions.session.isPaused(), isTrue);
      expect(rig.journal, ['save']);
    });

    test('should_save_running_game_when_resumed', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      await mustSucceed(rig.setPaused.execute(const SetPaused(true)));

      // Act
      final result = await rig.setPaused.execute(const SetPaused(false));

      // Assert
      expect(valueOf(result).paused, isFalse);
      expect(rig.sessions.session.isPaused(), isFalse);
    });

    test('should_change_nothing_when_pausing_a_paused_game', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first]);
      await mustSucceed(rig.setPaused.execute(const SetPaused(true)));

      // Act
      final result = await rig.setPaused.execute(const SetPaused(true));

      // Assert
      final response = valueOf(result);
      expect(response.paused, isTrue);
      expect(response.snapshot.moves, 1);
      expect(response.snapshot.score, const Score(10));
      expect(rig.sessions.session.current().moves, 1);
    });

    test('should_not_count_paused_time_when_game_is_resumed', () async {
      // Arrange
      final rig = PebbleRig(factory: const PebbleFactory(timed: true))
        ..withSavedGame();
      rig.clock.advance(const Duration(seconds: 3));
      await mustSucceed(rig.setPaused.execute(const SetPaused(true)));
      rig.clock.advance(const Duration(minutes: 10));
      await mustSucceed(rig.setPaused.execute(const SetPaused(false)));
      rig.clock.advance(const Duration(seconds: 2));

      // Act
      final result = await rig.getActiveGame.execute(const GetActiveGame());

      // Assert
      final response = switch (valueOf(result)) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an active game.'),
      };
      expect(response.playedTime, const Optional.of(Duration(seconds: 5)));
    });

    test('should_fail_with_game_finished_when_the_game_is_over', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first, PebbleRig.second, PebbleRig.third]);

      // Act
      final result = await rig.setPaused.execute(const SetPaused(true));

      // Assert
      expect(errorOf(result).code, 'game-finished');
      expect(rig.journal, isEmpty);
    });

    test(
      'should_fail_with_storage_unavailable_when_game_cannot_be_saved',
      () async {
        // Arrange
        final rig = PebbleRig()..withSavedGame();
        rig.sessions.saveFailure = storageDown;

        // Act
        final result = await rig.setPaused.execute(const SetPaused(true));

        // Assert
        expect(errorOf(result), storageDown);
      },
    );
  });
}
