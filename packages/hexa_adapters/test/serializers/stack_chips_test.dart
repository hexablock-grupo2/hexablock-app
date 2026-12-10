import 'package:hexa_adapters/src/serializers/stack_chips.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  group('stackChips', () {
    test('should_list_chips_bottom_first_when_stack_has_two_colours', () {
      // Arrange
      final stack = ColorStack(const [
        TileColor.red,
        TileColor.red,
        TileColor.blue,
      ]);

      // Act
      final chips = stackChips(stack);

      // Assert
      expect(chips, [TileColor.red, TileColor.red, TileColor.blue]);
    });

    test('should_list_one_chip_when_stack_has_one_chip', () {
      // Arrange
      final stack = ColorStack.of(TileColor.green, 1);

      // Act
      final chips = stackChips(stack);

      // Assert
      expect(chips, [TileColor.green]);
    });
  });
}
