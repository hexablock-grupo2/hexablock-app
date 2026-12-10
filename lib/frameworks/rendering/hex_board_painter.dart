import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_marks.dart';
import 'cell_palette.dart';
import 'hex_layout.dart';

/// Draws any [BoardView], the same painter for every variant: empty cells,
/// coloured cells, stacked layers and labels. It never asks which variant the
/// board belongs to; everything it needs is in the [CellView]s.
class HexBoardPainter extends CustomPainter {
  /// Draws [board] fitted into the canvas, or with [layout] when it is given
  /// (the tray feedback draws a piece at the size of the board's cells).
  HexBoardPainter({required this.board, required this.theme, this.layout})
    : _palette = CellPalette(theme);

  /// How far one chip of a pile rises above the one below, in hexagon sizes.
  static const double chipStep = 0.14;

  /// The most a whole pile may rise above its cell, in hexagon sizes. A tall
  /// pile gets closer chips, so it never leaves the board.
  static const double maxRise = 0.7;

  final BoardView board;
  final HexaTheme theme;
  final HexLayout? layout;
  final CellPalette _palette;

  /// The layout that fits [board] into [size], with room above for piles.
  /// The board view uses the same one, so taps land on the drawn cells.
  static HexLayout layoutFor(BoardView board, Size size) => HexLayout.fitting(
    [for (final cell in board.cells) (cell.q, cell.r)],
    size,
    extraTop: board.cells.any((cell) => cell.layers.isNotEmpty) ? maxRise : 0,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final fitted = layout ?? layoutFor(board, size);
    if (fitted.size <= 0) {
      return;
    }
    final gap = fitted.size * 0.08;
    // Flat cells first, then stacks from the top row down, so a stack that
    // rises over the row above is never covered by it.
    final stacks = [
      for (final cell in board.cells)
        if (cell.layers.isNotEmpty) cell,
    ]..sort((a, b) => a.r != b.r ? a.r.compareTo(b.r) : a.q.compareTo(b.q));
    for (final cell in board.cells) {
      if (cell.layers.isEmpty) {
        final token = switch (cell.color) {
          Present(:final value) => value,
          Empty() => null,
        };
        _drawHex(
          canvas,
          fitted,
          cell.q,
          cell.r,
          gap,
          token,
          marked: !cell.label.isPresent,
        );
        _drawLabelOf(canvas, fitted, cell);
      }
    }
    for (final cell in stacks) {
      _drawStack(canvas, fitted, cell, gap);
      _drawLabelOf(canvas, fitted, cell);
    }
  }

  void _drawLabelOf(Canvas canvas, HexLayout layout, CellView cell) {
    if (cell.label case Present(:final value)) {
      _drawLabel(canvas, layout, cell, value);
    }
  }

  void _drawHex(
    Canvas canvas,
    HexLayout layout,
    int q,
    int r,
    double gap,
    String? token, {
    Offset shift = Offset.zero,
    bool marked = false,
  }) {
    final corners = layout.cornersOf(q, r, inset: gap);
    final path = Path()..addPolygon([for (final c in corners) c + shift], true);
    final fill = _palette.colorFor(token);
    final border = token == null
        ? theme.emptyCellBorder
        : Color.lerp(fill, Colors.white, 0.35)!;
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = layout.size * 0.06,
      );
    final mark = marked ? _palette.markFor(token) : null;
    if (mark != null) {
      paintMark(
        canvas,
        mark,
        layout.centerOf(q, r) + shift,
        layout.size * 0.34,
        theme.onAccent.withValues(alpha: 0.8),
      );
    }
  }

  /// Layers bottom to top, each one shifted up so the pile looks 3D. Only the
  /// top chip is fully visible, so it alone carries the mark of its colour,
  /// unless the cell has a label.
  void _drawStack(Canvas canvas, HexLayout layout, CellView cell, double gap) {
    final count = cell.layers.length;
    final rise = math.min(chipStep, maxRise / math.max(1, count - 1));
    final step = layout.size * rise;
    for (var i = 0; i < count; i++) {
      _drawHex(
        canvas,
        layout,
        cell.q,
        cell.r,
        gap,
        cell.layers[i],
        shift: Offset(0, -step * i),
        marked: i == count - 1 && !cell.label.isPresent,
      );
    }
  }

  void _drawLabel(Canvas canvas, HexLayout layout, CellView cell, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: theme.onAccent,
          fontSize: layout.size * (text.length > 2 ? 0.5 : 0.7),
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final center = layout.centerOf(cell.q, cell.r);
    painter
      ..paint(canvas, center - Offset(painter.width / 2, painter.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(HexBoardPainter oldDelegate) =>
      oldDelegate.board != board ||
      oldDelegate.theme != theme ||
      oldDelegate.layout != layout;
}
