import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/theme/cell_finish.dart';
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
      cellFinish: const CellFinish(edgeWidth: 0.06, showMarks: true),
      emptyCellFinish: const CellFinish(edgeWidth: 0.06, showMarks: true),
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
      final theme = flat().copyWith(
        emptyCell: sameColour,
        emptyCellBorder: sameColour,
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
      final theme = flat().copyWith(
        emptyCell: sameColour,
        emptyCellBorder: sameColour,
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
        ], cellsCanStack: true);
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

    test('should_leave_room_for_piles_when_the_cells_can_stack', () {
      // Arrange
      const box = Size(200, 200);
      const cells = [
        CellView(q: 0, r: 0),
        CellView(q: 0, r: 1),
        CellView(q: 0, r: 2),
      ];
      const stacking = BoardView(cells, cellsCanStack: true);
      const flat = BoardView(cells);

      // Act
      final withRoom = HexBoardPainter.layoutFor(stacking, box);
      final without = HexBoardPainter.layoutFor(flat, box);

      // Assert
      expect(withRoom.size, lessThan(without.size));
    });

    test('should_keep_the_same_layout_when_the_first_pile_appears', () {
      // Arrange
      const box = Size(200, 200);
      const empty = BoardView([
        CellView(q: 0, r: 0),
        CellView(q: 0, r: 1),
        CellView(q: 0, r: 2),
      ], cellsCanStack: true);
      const piled = BoardView([
        CellView(q: 0, r: 0, layers: ['red', 'blue']),
        CellView(q: 0, r: 1),
        CellView(q: 0, r: 2),
      ], cellsCanStack: true);

      // Act
      final before = HexBoardPainter.layoutFor(empty, box);
      final after = HexBoardPainter.layoutFor(piled, box);

      // Assert
      expect(after.size, before.size);
      expect(after.origin, before.origin);
    });

    test('should_pick_the_pile_when_its_top_chip_is_over_the_cell_above', () {
      // Arrange
      const tall = BoardView([
        CellView(q: 0, r: 0),
        CellView(q: 0, r: 1, layers: ['red', 'blue', 'red', 'blue', 'red']),
      ], cellsCanStack: true);
      const layout = HexLayout(size: 40);
      // Inside cell (0, 0), near its lower right corner, where the top chip
      // of the pile below is drawn.
      final point = layout.centerOf(0, 0) + const Offset(20, 15);

      // Act
      final plain = layout.hexAt(point);
      final picked = HexBoardPainter.cellAt(tall, layout, point);

      // Assert
      expect(plain, (0, 0));
      expect(picked, (0, 1));
    });

    test('should_pick_the_flat_cell_when_no_pile_covers_the_point', () {
      // Arrange
      const flat = BoardView([
        CellView(q: 0, r: 0),
        CellView(q: 0, r: 1, layers: ['red']),
      ], cellsCanStack: true);
      const layout = HexLayout(size: 40);

      // Act
      final picked = HexBoardPainter.cellAt(
        flat,
        layout,
        layout.centerOf(0, 0),
      );

      // Assert
      expect(picked, (0, 0));
    });

    test('should_pick_nothing_when_the_point_is_outside_the_board', () {
      // Arrange
      const layout = HexLayout(size: 40);

      // Act
      final picked = HexBoardPainter.cellAt(
        board,
        layout,
        layout.centerOf(5, 5),
      );

      // Assert
      expect(picked, isNull);
    });
  });
}
