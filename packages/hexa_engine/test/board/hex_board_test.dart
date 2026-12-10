import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/fake_variant.dart';

void main() {
  group('HexBoard', () {
    HexBoard<Pebble> emptyBoard() => HexBoard.empty(HexagonShape(2));

    test('should_return_empty_when_cell_was_never_set', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final cell = board.cellAt(HexCoord.origin);

      // Assert
      expect(cell, const Optional<Pebble>.empty());
    });

    test('should_return_the_cell_when_it_was_put', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final updated = board.put(const HexCoord(1, 0), const Pebble(5));

      // Assert
      expect(
        updated.cellAt(const HexCoord(1, 0)),
        const Optional.of(Pebble(5)),
      );
    });

    test('should_keep_old_board_unchanged_when_a_cell_is_put', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final updated = board.put(HexCoord.origin, const Pebble(1));

      // Assert
      expect(board.cellAt(HexCoord.origin).isPresent, isFalse);
      expect(updated.cellAt(HexCoord.origin).isPresent, isTrue);
    });

    test('should_replace_the_cell_when_putting_on_an_occupied_coord', () {
      // Arrange
      final board = emptyBoard().put(HexCoord.origin, const Pebble(1));

      // Act
      final updated = board.put(HexCoord.origin, const Pebble(9));

      // Assert
      expect(updated.cellAt(HexCoord.origin), const Optional.of(Pebble(9)));
      expect(board.cellAt(HexCoord.origin), const Optional.of(Pebble(1)));
    });

    test('should_throw_when_putting_outside_the_board', () {
      // Arrange
      final board = emptyBoard();

      // Act
      void act() => board.put(const HexCoord(3, 0), const Pebble(1));

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_empty_cell_when_cleared', () {
      // Arrange
      final board = emptyBoard().put(HexCoord.origin, const Pebble(1));

      // Act
      final cleared = board.clear(HexCoord.origin);

      // Assert
      expect(cleared.cellAt(HexCoord.origin).isPresent, isFalse);
      expect(cleared.isEmptyAt(HexCoord.origin), isTrue);
    });

    test('should_keep_old_board_unchanged_when_a_cell_is_cleared', () {
      // Arrange
      final board = emptyBoard().put(HexCoord.origin, const Pebble(1));

      // Act
      final cleared = board.clear(HexCoord.origin);

      // Assert
      expect(board.cellAt(HexCoord.origin).isPresent, isTrue);
      expect(cleared, isNot(same(board)));
    });

    test('should_return_same_board_when_clearing_an_empty_cell', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final cleared = board.clear(HexCoord.origin);

      // Assert
      expect(cleared, same(board));
    });

    test(
      'should_return_same_board_when_clearing_a_coord_outside_the_board',
      () {
        // Arrange
        final board = emptyBoard();

        // Act
        final cleared = board.clear(const HexCoord(9, 9));

        // Assert
        expect(cleared, same(board));
      },
    );

    test('should_be_empty_at_a_free_cell_when_the_cell_is_on_the_board', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final isEmpty = board.isEmptyAt(const HexCoord(2, 0));

      // Assert
      expect(isEmpty, isTrue);
    });

    test('should_not_be_empty_at_an_occupied_cell_when_a_cell_was_put', () {
      // Arrange
      final board = emptyBoard().put(HexCoord.origin, const Pebble(1));

      // Act
      final isEmpty = board.isEmptyAt(HexCoord.origin);

      // Assert
      expect(isEmpty, isFalse);
    });

    test('should_not_be_empty_when_the_coord_is_outside_the_board', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final isEmpty = board.isEmptyAt(const HexCoord(3, 0));

      // Assert
      expect(isEmpty, isFalse);
    });

    test('should_answer_empty_when_reading_a_coord_outside_the_board', () {
      // Arrange
      final board = emptyBoard();

      // Act
      final cell = board.cellAt(const HexCoord(7, 7));

      // Assert
      expect(cell.isPresent, isFalse);
    });

    test('should_hold_all_cells_independently_when_many_are_put', () {
      // Arrange
      final cells = {
        const HexCoord(0, 0): const Pebble(1),
        const HexCoord(1, 0): const Pebble(2),
        const HexCoord(-2, 2): const Pebble(3),
      };

      // Act
      final board = boardWith(2, cells);

      // Assert
      expect(contentsOf(board), cells);
    });
  });
}
