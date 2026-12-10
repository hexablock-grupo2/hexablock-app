import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

VariantDescriptor _descriptor({
  required bool hasUndo,
  required bool hasRedo,
  required bool timed,
}) => VariantDescriptor(
  gameId: const GameId('fake-game'),
  hasLevels: false,
  hasUndo: hasUndo,
  hasRedo: hasRedo,
  timed: timed,
  leaderboardUnit: LeaderboardUnit.points,
  maxStars: const Optional.empty(),
);

void main() {
  group('GameScreenState.initial', () {
    final now = DateTime.utc(2026, 12, 10);

    test('should_show_undo_redo_and_stopwatch_when_descriptor_has_them', () {
      // Arrange
      final variant = _descriptor(hasUndo: true, hasRedo: true, timed: true);

      // Act
      final state = GameScreenState.initial(variant, now);

      // Assert
      expect(state.showUndo, isTrue);
      expect(state.showRedo, isTrue);
      expect(state.playedTime, const Optional.of(Duration.zero));
      expect(state.capturedAt, now);
    });

    test('should_hide_undo_redo_and_stopwatch_when_descriptor_lacks_them', () {
      // Arrange
      final variant = _descriptor(hasUndo: false, hasRedo: false, timed: false);

      // Act
      final state = GameScreenState.initial(variant, now);

      // Assert
      expect(state.showUndo, isFalse);
      expect(state.showRedo, isFalse);
      expect(state.playedTime, const Optional<Duration>.empty());
    });

    test('should_be_an_unfinished_empty_game_when_nothing_is_loaded', () {
      // Arrange
      final variant = _descriptor(hasUndo: false, hasRedo: false, timed: false);

      // Act
      final state = GameScreenState.initial(variant, now);

      // Assert
      expect(state.gameId, const GameId('fake-game'));
      expect(state.board.cells, isEmpty);
      expect(state.panel.tray.key, 'tray.none');
      expect(state.finished, isFalse);
      expect(state.result.isPresent, isFalse);
    });
  });
}
