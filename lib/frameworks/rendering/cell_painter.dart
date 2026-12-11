import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_marks.dart';
import 'cell_palette.dart';
import 'hex_layout.dart';

/// How a cell looks at one moment of an animation.
@immutable
class CellPose {
  const CellPose({
    this.scale = 1,
    this.opacity = 1,
    this.flash = 0,
    this.lost = 0,
    this.offset = Offset.zero,
  });

  /// A cell that does not move.
  static const CellPose still = CellPose();

  /// Size of the cell, where 1 is its real size.
  final double scale;

  /// From 0 (not seen) to 1.
  final double opacity;

  /// How white the cell is, from 0 (its own colour) to 1.
  final double flash;

  /// How much it has the colour of a lost game, from 0 to 1.
  final double lost;

  /// How far the cell is from its place, in hexagon sizes.
  final Offset offset;
}

/// Draws one [CellView]: an empty cell, a coloured one or a pile of chips,
/// with its mark or its label. Boards, trays and animations all use it.
class CellPainter {
  CellPainter(this._theme) : _palette = CellPalette(_theme);

  /// How far one chip of a pile rises above the one below, in hexagon sizes.
  static const double chipStep = 0.14;

  /// The most a whole pile may rise above its cell, in hexagon sizes. A tall
  /// pile gets closer chips, so it never leaves the board.
  static const double maxRise = 0.7;

  final HexaTheme _theme;
  final CellPalette _palette;

  /// How far one chip rises above the one below in a pile of [count] chips,
  /// in hexagon sizes.
  static double riseOf(int count) =>
      math.min(chipStep, maxRise / math.max(1, count - 1));

  /// How high a chip is over its cell when [under] chips are below it, in
  /// hexagon sizes.
  static double heightOver(int under) => under * riseOf(under + 1);

  /// Draws [cell] around [center], with hexagons of [size] pixels. The
  /// coordinates of the cell are not used, so it can be drawn between cells.
  void paint(
    Canvas canvas,
    CellView cell, {
    required Offset center,
    required double size,
    CellPose pose = CellPose.still,
  }) {
    if (size <= 0 || pose.scale <= 0 || pose.opacity <= 0) {
      return;
    }
    final place = center + pose.offset * size;
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(pose.scale);
    if (cell.layers.isEmpty) {
      final token = switch (cell.color) {
        Present(:final value) => value,
        Empty() => null,
      };
      _drawHex(canvas, size, token, pose, marked: !cell.label.isPresent);
    } else {
      _drawPile(canvas, size, cell, pose);
    }
    if (cell.label case Present(:final value)) {
      _drawLabel(canvas, size, value, pose);
    }
    canvas.restore();
  }

  /// Layers bottom to top, each one shifted up so the pile looks 3D. Only the
  /// top chip is fully visible, so it alone carries the mark of its colour,
  /// unless the cell has a label.
  void _drawPile(Canvas canvas, double size, CellView cell, CellPose pose) {
    final count = cell.layers.length;
    final step = size * riseOf(count);
    for (var i = 0; i < count; i++) {
      canvas
        ..save()
        ..translate(0, -step * i);
      _drawHex(
        canvas,
        size,
        cell.layers[i],
        pose,
        marked: i == count - 1 && !cell.label.isPresent,
      );
      canvas.restore();
    }
  }

  void _drawHex(
    Canvas canvas,
    double size,
    String? token,
    CellPose pose, {
    required bool marked,
  }) {
    final corners = HexLayout(size: size).cornersOf(0, 0, inset: size * 0.08);
    final path = Path()..addPolygon(corners, true);
    final own = _palette.colorFor(token);
    final face = Color.lerp(own, _theme.lostCell, pose.lost)!;
    final fill = Color.lerp(face, Colors.white, pose.flash)!;
    final edge = token == null
        ? _theme.emptyCellBorder
        : Color.lerp(own, Colors.white, 0.35)!;
    final border = Color.lerp(edge, _theme.lostCellBorder, pose.lost)!;
    canvas
      ..drawPath(path, Paint()..color = _seen(fill, pose))
      ..drawPath(
        path,
        Paint()
          ..color = _seen(border, pose)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size * 0.06,
      );
    final mark = marked ? _palette.markFor(token) : null;
    if (mark != null) {
      paintMark(
        canvas,
        mark,
        Offset.zero,
        size * 0.34,
        _seen(_theme.onAccent.withValues(alpha: 0.8), pose),
      );
    }
  }

  void _drawLabel(Canvas canvas, double size, String text, CellPose pose) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _seen(_theme.onAccent, pose),
          fontSize: size * (text.length > 2 ? 0.5 : 0.7),
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, Offset(-painter.width / 2, -painter.height / 2))
      ..dispose();
  }

  Color _seen(Color color, CellPose pose) =>
      color.withValues(alpha: color.a * pose.opacity);
}
