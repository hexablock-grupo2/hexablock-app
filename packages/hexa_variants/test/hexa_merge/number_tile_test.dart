import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  group('NumberTile', () {
    // APP-04 number_tile #01
    test('should_accept_a_value_when_it_is_a_power_of_two_from_two', () {
      // Arrange
      const values = [2, 4, 8, 16, 1024, 2048];

      // Act
      final tiles = values.map(NumberTile.new);

      // Assert
      expect(tiles.map((tile) => tile.value), values);
    });

    // APP-04 number_tile #02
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

    // APP-04 number_tile #03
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

    // APP-04 number_tile #04
    test('should_give_twice_the_number_when_two_tiles_merge', () {
      // Arrange
      final tile = NumberTile(8);

      // Act
      final merged = tile.mergeWith(NumberTile(8));

      // Assert
      expect(merged, NumberTile(16));
    });

    // APP-04 number_tile #05
    test('should_be_equal_when_the_number_is_the_same', () {
      // Arrange
      final tile = NumberTile(4);

      // Act
      final sameHash = tile.hashCode == NumberTile(4).hashCode;

      // Assert
      expect(tile, NumberTile(4));
      expect(sameHash, isTrue);
      expect(tile, isNot(NumberTile(8)));
      expect(tile.toString(), 'NumberTile(4)');
    });
  });

  group('Slide', () {
    // APP-04 number_tile #06
    test('should_be_equal_when_the_direction_is_the_same', () {
      // Arrange
      const slide = Slide(HexDirection.east);

      // Act
      final sameHash =
          slide.hashCode == const Slide(HexDirection.east).hashCode;

      // Assert
      expect(slide, const Slide(HexDirection.east));
      expect(sameHash, isTrue);
      expect(slide, isNot(const Slide(HexDirection.west)));
      expect(slide.toString(), 'Slide(east)');
    });
  });
}
