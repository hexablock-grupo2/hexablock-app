import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_painter.dart';
import 'hex_layout.dart';

/// Draws any [BoardView], the same painter for every variant: empty cells,
/// coloured cells, stacked layers and labels. It never asks which variant the
/// board belongs to; everything it needs is in the [CellView]s.
class HexBoardPainter extends CustomPainter {
  /// Draws [board] fitted into the canvas, or with [layout] when it is given
  /// (the tray feedback draws a piece at the size of the board's cells).
  HexBoardPainter({
    required this.board,
    required this.theme,
    this.layout,
    this.poses = const {},
  }) : _cells = CellPainter(theme);

  /// How far one chip of a pile rises above the one below, in hexagon sizes.
  static const double chipStep = CellPainter.chipStep;

  /// The most a whole pile may rise above its cell, in hexagon sizes.
  static const double maxRise = CellPainter.maxRise;

  final BoardView board;
  final HexaTheme theme;
  final HexLayout? layout;

  /// The cells that are moving, by their coordinates. The empty cell is seen
  /// under each one.
  final Map<(int, int), CellPose> poses;

  final CellPainter _cells;

  /// The layout that fits [board] into [size]. A board whose cells can stack
  /// always keeps room above for piles, so it does not change its size when
  /// the first pile appears or the last one goes. The board view uses the
  /// same layout, so taps land on the drawn cells.
  static HexLayout layoutFor(BoardView board, Size size) => HexLayout.fitting(
    [for (final cell in board.cells) (cell.q, cell.r)],
    size,
    extraTop: board.cellsCanStack ? maxRise : 0,
  );

  /// The cell of [board] that the player sees at [point] with [layout]: a
  /// pile counts where its chips are drawn, which can be over the cell
  /// above, and the topmost pile wins. Null when no cell is there.
  static (int, int)? cellAt(BoardView board, HexLayout layout, Offset point) {
    for (final cell in _pilesOf(board).reversed) {
      final count = cell.layers.length;
      final step = layout.size * CellPainter.riseOf(count);
      for (var i = count - 1; i >= 0; i--) {
        if (layout.hexAt(point + Offset(0, step * i)) == (cell.q, cell.r)) {
          return (cell.q, cell.r);
        }
      }
    }
    final hex = layout.hexAt(point);
    return board.cells.any((cell) => (cell.q, cell.r) == hex) ? hex : null;
  }

  /// The cells of [board] that have something on them.
  static Iterable<CellView> filledCellsOf(BoardView board) => board.cells.where(
    (cell) =>
        cell.color.isPresent || cell.label.isPresent || cell.layers.isNotEmpty,
  );

  /// The cells of [board] with chips, from the top row down.
  static List<CellView> _pilesOf(BoardView board) => [
    for (final cell in board.cells)
      if (cell.layers.isNotEmpty) cell,
  ]..sort((a, b) => a.r != b.r ? a.r.compareTo(b.r) : a.q.compareTo(b.q));

  @override
  void paint(Canvas canvas, Size size) {
    final fitted = layout ?? layoutFor(board, size);
    if (fitted.size <= 0) {
      return;
    }
    // Flat cells first, then stacks from the top row down, so a stack that
    // rises over the row above is never covered by it. A flat cell that moves
    // can grow over its neighbours, so it is last.
    final moving = <CellView>[];
    for (final cell in board.cells) {
      final moves = poses.containsKey((cell.q, cell.r));
      if (moves) {
        _drawCell(canvas, fitted, CellView(q: cell.q, r: cell.r));
      }
      if (cell.layers.isEmpty) {
        moves ? moving.add(cell) : _drawCell(canvas, fitted, cell);
      }
    }
    for (final cell in [..._pilesOf(board), ...moving]) {
      _drawCell(
        canvas,
        fitted,
        cell,
        poses[(cell.q, cell.r)] ?? CellPose.still,
      );
    }
  }

  void _drawCell(
    Canvas canvas,
    HexLayout layout,
    CellView cell, [
    CellPose pose = CellPose.still,
  ]) => _cells.paint(
    canvas,
    cell,
    center: layout.centerOf(cell.q, cell.r),
    size: layout.size,
    pose: pose,
  );

  @override
  bool shouldRepaint(HexBoardPainter oldDelegate) =>
      oldDelegate.board != board ||
      oldDelegate.theme != theme ||
      oldDelegate.layout != layout ||
      oldDelegate.poses != poses;
}
