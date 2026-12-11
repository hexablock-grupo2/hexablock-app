import 'package:material_ui/material_ui.dart';

import '../../adapters/presentation/board_view.dart';
import '../theme/hexa_theme.dart';
import 'hex_layout.dart';

/// Draws any [BoardView] (the same painter for every variant): empty cells,
/// coloured cells, stacked layers and labels. It never asks which variant
/// the board belongs to; everything it needs is in the [CellView]s.
class HexBoardPainter extends CustomPainter {
  HexBoardPainter({required this.board, required this.theme});

  final BoardView board;
  final HexaTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = HexLayout.fitting([
      for (final cell in board.cells) (cell.q, cell.r),
    ], size);
    if (layout.size <= 0) return;
    final gap = layout.size * 0.08;
    // Flat cells first, then stacks from the top row down, so a stack that
    // rises over the row above is never covered by it.
    final stacks = [
      for (final cell in board.cells)
        if (cell.layers.isNotEmpty) cell,
    ]..sort((a, b) => a.r != b.r ? a.r.compareTo(b.r) : a.q.compareTo(b.q));
    for (final cell in board.cells) {
      if (cell.layers.isEmpty) {
        _drawHex(canvas, layout, cell.q, cell.r, gap, cell.color);
        _drawLabelOf(canvas, layout, cell);
      }
    }
    for (final cell in stacks) {
      _drawStack(canvas, layout, cell, gap);
      _drawLabelOf(canvas, layout, cell);
    }
  }

  void _drawLabelOf(Canvas canvas, HexLayout layout, CellView cell) {
    final label = cell.label;
    if (label != null) _drawLabel(canvas, layout, cell, label);
  }

  void _drawHex(
    Canvas canvas,
    HexLayout layout,
    int q,
    int r,
    double gap,
    String? token, {
    Offset shift = Offset.zero,
  }) {
    final corners = layout.cornersOf(q, r, inset: gap);
    final path = Path()..addPolygon([for (final c in corners) c + shift], true);
    final fill = theme.colorFor(token);
    final border = token == null
        ? theme.emptyCellBorder
        : Color.lerp(fill, theme.textPrimary, 0.35)!;
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = layout.size * 0.06,
      );
  }

  /// Layers bottom to top, each one shifted up so the pile looks 3D.
  void _drawStack(Canvas canvas, HexLayout layout, CellView cell, double gap) {
    final step = layout.size * 0.14;
    for (var i = 0; i < cell.layers.length; i++) {
      _drawHex(
        canvas,
        layout,
        cell.q,
        cell.r,
        gap,
        cell.layers[i],
        shift: Offset(0, -step * i),
      );
    }
  }

  void _drawLabel(Canvas canvas, HexLayout layout, CellView cell, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: theme.onPiece,
          fontSize: layout.size * (text.length > 2 ? 0.5 : 0.7),
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final center = layout.centerOf(cell.q, cell.r);
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(HexBoardPainter oldDelegate) =>
      !identical(oldDelegate.board, board) || oldDelegate.theme != theme;
}
