import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('UnlimitedUndo', () {
    test('should_keep_every_move_and_allow_every_undo_when_unlimited', () {
      // Arrange
      const policy = UnlimitedUndo();

      // Act
      final keepsMany = policy.canKeep(10000);
      final allowsMany = policy.canUndoAgain(10000);

      // Assert
      expect(keepsMany, isTrue);
      expect(allowsMany, isTrue);
    });
  });

  group('LimitedUndo', () {
    test('should_keep_only_the_allowed_moves_when_limited', () {
      // Arrange
      final policy = LimitedUndo(moves: 2, uses: 1);

      // Act
      final results = [policy.canKeep(1), policy.canKeep(2), policy.canKeep(3)];

      // Assert
      expect(results, [true, true, false]);
    });

    test('should_allow_undo_only_until_the_uses_are_spent_when_limited', () {
      // Arrange
      final policy = LimitedUndo(moves: 1, uses: 2);

      // Act
      final results = [
        policy.canUndoAgain(0),
        policy.canUndoAgain(1),
        policy.canUndoAgain(2),
      ];

      // Assert
      expect(results, [true, true, false]);
    });

    test('should_expose_the_limits_when_built', () {
      // Arrange
      final policy = LimitedUndo(moves: 3, uses: 4);

      // Act
      final limits = (policy.moves, policy.uses);

      // Assert
      expect(limits, (3, 4));
    });
  });

  group('VariantCapabilities', () {
    test('should_offer_nothing_when_no_capability_is_given', () {
      // Arrange
      final capabilities = VariantCapabilities();

      // Act
      final offered = [
        capabilities.undo.isPresent,
        capabilities.redo,
        capabilities.timed,
      ];

      // Assert
      expect(offered, [false, false, false]);
    });

    test('should_accept_redo_when_undo_is_given', () {
      // Arrange
      final capabilities = VariantCapabilities(
        undo: const Optional.of(UnlimitedUndo()),
        redo: true,
      );

      // Act
      final redo = capabilities.redo;

      // Assert
      expect(redo, isTrue);
    });
  });
}
