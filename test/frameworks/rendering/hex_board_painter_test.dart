import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

void main() {
  const board = BoardView([
    CellView(q: 0, r: 0, color: Optional.of('blue'), label: Optional.of('8')),
    CellView(q: 1, r: 0, layers: ['red', 'green']),
    CellView(q: 0, r: 1),
  ]);

  test('should_not_repaint_when_board_and_theme_are_the_same', () {
    // Arrange
    final previous = HexBoardPainter(board: board, theme: HexaTheme.dark);
    final next = HexBoardPainter(board: board, theme: HexaTheme.dark);

    // Act
    final repaint = next.shouldRepaint(previous);

    // Assert
    expect(repaint, isFalse);
  });

  test('should_repaint_when_board_changes', () {
    // Arrange
    final previous = HexBoardPainter(board: board, theme: HexaTheme.dark);
    final next = HexBoardPainter(
      board: const BoardView([CellView(q: 0, r: 0)]),
      theme: HexaTheme.dark,
    );

    // Act
    final repaint = next.shouldRepaint(previous);

    // Assert
    expect(repaint, isTrue);
  });

  testWidgets('should_paint_without_errors_when_board_mixes_cell_kinds', (
    tester,
  ) async {
    // Arrange
    final painter = HexBoardPainter(board: board, theme: HexaTheme.dark);

    // Act
    await tester.pumpWidget(
      Center(
        child: SizedBox(
          width: 200,
          height: 200,
          child: CustomPaint(painter: painter),
        ),
      ),
    );

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_paint_without_errors_when_board_has_no_cells', (
    tester,
  ) async {
    // Arrange
    final painter = HexBoardPainter(
      board: BoardView.empty,
      theme: HexaTheme.dark,
    );

    // Act
    await tester.pumpWidget(
      Center(
        child: SizedBox(
          width: 200,
          height: 200,
          child: CustomPaint(painter: painter),
        ),
      ),
    );

    // Assert
    expect(tester.takeException(), isNull);
  });

  group('marks and piles', () {
    const size = Size(120, 120);
    const sameColour = Color(0xFF4AA8FF);

    /// A theme where every colour token has the same colour, so a picture can
    /// only differ by its marks.
    HexaTheme flat() => HexaTheme.dark.copyWith(
      pieceColors: const {'red': sameColour, 'blue': sameColour},
    );

    BoardView oneCell(CellView cell) => BoardView([cell]);

    testWidgets(
      'should_draw_different_pictures_when_only_the_colour_token_differs',
      (tester) async {
        // Arrange
        final theme = flat();
        final red = HexBoardPainter(
          board: oneCell(const CellView(q: 0, r: 0, color: Optional.of('red'))),
          theme: theme,
        );
        final blue = HexBoardPainter(
          board: oneCell(
            const CellView(q: 0, r: 0, color: Optional.of('blue')),
          ),
          theme: theme,
        );

        // Act
        final redPixels = await paintToPixels(tester, red, size);
        final bluePixels = await paintToPixels(tester, blue, size);

        // Assert
        expect(redPixels.sameAs(bluePixels), isFalse);
      },
    );

    testWidgets(
      'should_draw_the_same_picture_when_the_colour_token_is_the_same',
      (tester) async {
        // Arrange
        final theme = flat();
        HexBoardPainter paint() => HexBoardPainter(
          board: oneCell(const CellView(q: 0, r: 0, color: Optional.of('red'))),
          theme: theme,
        );

        // Act
        final first = await paintToPixels(tester, paint(), size);
        final second = await paintToPixels(tester, paint(), size);

        // Assert
        expect(first.sameAs(second), isTrue);
      },
    );

    testWidgets('should_draw_no_mark_when_the_cell_has_a_label', (
      tester,
    ) async {
      // Arrange
      // Same fill and same border for a coloured cell and an empty one, so a
      // difference could only come from a mark.
      final theme = HexaTheme.dark.copyWith(
        pieceColors: const {'red': sameColour},
        emptyCell: sameColour,
        emptyCellBorder: Color.lerp(sameColour, Colors.white, 0.35),
      );
      final labelled = HexBoardPainter(
        board: oneCell(
          const CellView(
            q: 0,
            r: 0,
            color: Optional.of('red'),
            label: Optional.of('8'),
          ),
        ),
        theme: theme,
      );
      final plain = HexBoardPainter(
        board: oneCell(const CellView(q: 0, r: 0, label: Optional.of('8'))),
        theme: theme,
      );

      // Act
      final withToken = await paintToPixels(tester, labelled, size);
      final without = await paintToPixels(tester, plain, size);

      // Assert
      expect(withToken.sameAs(without), isTrue);
    });

    testWidgets('should_draw_a_mark_when_a_coloured_cell_has_no_label', (
      tester,
    ) async {
      // Arrange
      final theme = HexaTheme.dark.copyWith(
        pieceColors: const {'red': sameColour},
        emptyCell: sameColour,
        emptyCellBorder: Color.lerp(sameColour, Colors.white, 0.35),
      );
      final coloured = HexBoardPainter(
        board: oneCell(const CellView(q: 0, r: 0, color: Optional.of('red'))),
        theme: theme,
      );
      final empty = HexBoardPainter(
        board: oneCell(const CellView(q: 0, r: 0)),
        theme: theme,
      );

      // Act
      final withMark = await paintToPixels(tester, coloured, size);
      final without = await paintToPixels(tester, empty, size);

      // Assert
      expect(withMark.sameAs(without), isFalse);
    });

    testWidgets(
      'should_keep_a_tall_pile_inside_the_box_when_it_is_in_the_top_row',
      (tester) async {
        // Arrange
        const margin = 60;
        final pile = BoardView([
          CellView(
            q: 0,
            r: -1,
            layers: [for (var i = 0; i < 10; i++) i.isEven ? 'red' : 'blue'],
          ),
          const CellView(q: 1, r: -1),
          const CellView(q: -1, r: 0),
          const CellView(q: 0, r: 0),
          const CellView(q: 1, r: 0),
          const CellView(q: -1, r: 1),
          const CellView(q: 0, r: 1),
        ]);
        final painter = HexBoardPainter(board: pile, theme: HexaTheme.dark);

        // Act
        final pixels = await paintToPixels(
          tester,
          painter,
          const Size(200, 200),
          margin: margin,
        );

        // Assert
        expect(pixels.isDrawn(margin + 100, margin + 100), isTrue);
        expect(pixels.marginIsEmpty(margin), isTrue);
      },
    );

    test('should_leave_room_for_piles_when_a_cell_has_chips', () {
      // Arrange
      const box = Size(200, 200);
      const pile = BoardView([
        CellView(q: 0, r: 0, layers: ['red', 'blue']),
        CellView(q: 0, r: 1),
        CellView(q: 0, r: 2),
      ]);
      const flat = BoardView([
        CellView(q: 0, r: 0),
        CellView(q: 0, r: 1),
        CellView(q: 0, r: 2),
      ]);

      // Act
      final withPile = HexBoardPainter.layoutFor(pile, box);
      final without = HexBoardPainter.layoutFor(flat, box);

      // Assert
      expect(withPile.size, lessThan(without.size));
    });
  });
}
