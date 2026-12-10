import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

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
}
