import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('Piece', () {
    final bar = Piece(const [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)]);

    test('should_throw_argument_error_when_piece_has_no_cells', () {
      // Arrange
      Piece build() => Piece(const []);

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_translate_cells_when_anchored_at_a_coord', () {
      // Arrange
      const anchor = HexCoord(-1, 2);

      // Act
      final placed = bar.placedAt(anchor);

      // Assert
      expect(placed, [
        const HexCoord(-1, 2),
        const HexCoord(0, 2),
        const HexCoord(1, 2),
      ]);
    });

    test('should_order_cells_by_row_then_column_when_placed', () {
      // Arrange
      final piece = Piece(const [
        HexCoord(1, 1),
        HexCoord(0, 1),
        HexCoord(1, 0),
        HexCoord(0, 0),
      ]);

      // Act
      final placed = piece.placedAt(HexCoord.origin);

      // Assert
      expect(placed, [
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(0, 1),
        const HexCoord(1, 1),
      ]);
    });

    test(
      'should_not_allow_changing_the_placed_cells_when_they_are_returned',
      () {
        // Arrange
        final placed = bar.placedAt(HexCoord.origin);

        // Act
        void act() => placed.add(const HexCoord(9, 9));

        // Assert
        expect(act, throwsUnsupportedError);
      },
    );

    test('should_return_original_shape_when_rotated_six_times', () {
      // Arrange
      final piece = Piece(const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(1, 1),
      ]);

      // Act
      final rotated = piece.rotated60(6);

      // Assert
      expect(rotated, piece);
    });

    test(
      'should_return_original_shape_when_rotated_step_by_step_six_times',
      () {
        // Arrange
        var piece = Piece(const [
          HexCoord(0, 0),
          HexCoord(1, 0),
          HexCoord(1, 1),
        ]);
        final original = piece;

        // Act
        for (var turn = 0; turn < 6; turn++) {
          piece = piece.rotated60(1);
        }

        // Assert
        expect(piece, original);
      },
    );

    test('should_change_shape_when_an_asymmetric_piece_is_rotated_once', () {
      // Arrange
      final piece = bar;

      // Act
      final rotated = piece.rotated60(1);

      // Assert
      expect(rotated, isNot(piece));
      expect(rotated.placedAt(HexCoord.origin), [
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(0, 2),
      ]);
    });

    test('should_undo_the_turn_when_rotated_by_the_opposite_steps', () {
      // Arrange
      final piece = bar;

      // Act
      final back = piece.rotated60(2).rotated60(-2);

      // Assert
      expect(back, piece);
    });

    test('should_keep_original_unchanged_when_rotated', () {
      // Arrange
      final before = bar.placedAt(HexCoord.origin);

      // Act
      final rotated = bar.rotated60(3);

      // Assert
      expect(bar.placedAt(HexCoord.origin), before);
      expect(rotated, isNot(bar));
    });

    test('should_cover_the_same_cells_when_rotated_a_half_turn_twice', () {
      // Arrange
      final piece = bar;

      // Act
      final rotated = piece.rotated60(3).rotated60(3);

      // Assert
      expect(rotated, piece);
    });

    test('should_be_equal_when_cells_are_the_same_in_another_order', () {
      // Arrange
      final first = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);
      final second = Piece(const [HexCoord(1, 0), HexCoord(0, 0)]);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_cells_differ', () {
      // Arrange
      final first = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);
      final second = Piece(const [HexCoord(0, 0), HexCoord(0, 1)]);
      final bigger = Piece(const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(2, 0),
      ]);

      // Act
      final sameSize = first == second;
      final differentSize = first == bigger;

      // Assert
      expect(sameSize, isFalse);
      expect(differentSize, isFalse);
    });

    test('should_count_a_cell_once_when_it_is_listed_twice', () {
      // Arrange
      final piece = Piece(const [HexCoord(0, 0), HexCoord(0, 0)]);

      // Act
      final placed = piece.placedAt(HexCoord.origin);

      // Assert
      expect(placed, [HexCoord.origin]);
    });

    test('should_describe_its_cells_when_converted_to_text', () {
      // Arrange
      final piece = Piece(const [HexCoord(0, 0)]);

      // Act
      final text = piece.toString();

      // Assert
      expect(text, contains('HexCoord(0, 0)'));
    });
  });
}
