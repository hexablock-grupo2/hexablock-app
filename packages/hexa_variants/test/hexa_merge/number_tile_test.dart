import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  group('NumberTile', () {
    test('should_accept_a_value_when_it_is_a_power_of_two_from_two', () {
      // Arrange
      const values = [2, 4, 8, 16, 1024, 2048];

      // Act
      final tiles = values.map(NumberTile.new);

      // Assert
      expect(tiles.map((tile) => tile.value), values);
    });

    test('should_refuse_a_value_when_it_is_not_a_power_of_two_from_two', () {
      // Arrange
      const invalid = [-2, 0, 1, 3, 6, 12, 100];

      // Act
      final attempts = [for (final value in invalid) () => NumberTile(value)];

      // Assert
      for (final attempt in attempts) {
        expect(attempt, throwsArgumentError);
      }
    });

    test('should_merge_with_another_tile_when_the_numbers_are_equal', () {
      // Arrange
      final tile = NumberTile(8);

      // Act
      final withSame = tile.canMergeWith(NumberTile(8));
      final withOther = tile.canMergeWith(NumberTile(16));

      // Assert
      expect(withSame, isTrue);
      expect(withOther, isFalse);
    });

    test('should_give_twice_the_number_when_two_tiles_merge', () {
      // Arrange
      final tile = NumberTile(8);

      // Act
      final merged = tile.mergeWith(NumberTile(8));

      // Assert
      expect(merged, NumberTile(16));
    });

    test('should_be_equal_when_the_number_is_the_same', () {
      // Arrange
      final tile = NumberTile(4);

      // Act
      final equal = tile == NumberTile(4);

      // Assert
      expect(equal, isTrue);
      expect(tile, isNot(NumberTile(8)));
    });
  });
}
