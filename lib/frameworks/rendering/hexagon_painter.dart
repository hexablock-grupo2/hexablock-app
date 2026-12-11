import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cell_finish.dart';
import 'hex_layout.dart';

/// Draws hexagons with one [CellFinish]. It applies whatever the finish has,
/// so a new theme needs no new code here.
class HexagonPainter {
  const HexagonPainter(this._finish);

  /// From the middle of a hexagon to a corner, in hexagon sizes: the rest is
  /// the gap between cells.
  static const double _radius = 0.92;

  /// How many points a rough side has, and the seed that places them.
  static const int _roughPoints = 4;
  static const int _roughSeed = 1;

  final CellFinish _finish;

  /// Draws a hexagon of [size] pixels around the origin. One that is [inside]
  /// a pile is nearly hidden, so it is drawn without shadows or shine.
  void paint(
    Canvas canvas,
    double size, {
    required Color face,
    required Color edge,
    required bool inside,
  }) {
    final shape = _shape(size);
    if (!inside) {
      _drawShadows(canvas, shape, size);
    }
    canvas.drawPath(shape, Paint()..color = face);
    if (!inside) {
      _drawShine(canvas, shape, size, face);
    }
    final width = inside ? _finish.stackedEdgeWidth : _finish.edgeWidth;
    if (width > 0) {
      _drawEdge(canvas, shape, size, edge, width, glows: !inside);
    }
  }

  void _drawEdge(
    Canvas canvas,
    Path shape,
    double size,
    Color color,
    double width, {
    required bool glows,
  }) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * width;
    if (glows && _finish.glow > 0) {
      canvas.drawPath(
        shape,
        Paint.from(line)..maskFilter = _blur(_finish.glow * size),
      );
    }
    canvas.drawPath(shape, line);
  }

  Path _shape(double size) {
    final corners = HexLayout(size: size)
        .cornersOf(0, 0, inset: size * (1 - _radius));
    if (_finish.cornerRadius > 0) {
      return _rounded(corners, size * _radius * _finish.cornerRadius);
    }
    if (_finish.roughness > 0) {
      return _rough(corners);
    }
    return Path()..addPolygon(corners, true);
  }

  /// A hexagon whose corners are arcs of [radius].
  Path _rounded(List<Offset> corners, double radius) {
    final side = (corners[1] - corners[0]).distance;
    // Where the arc of a 120 degree corner starts, as a share of the side.
    final share = radius / math.sqrt(3) / side;
    final path = Path();
    for (var i = 0; i < corners.length; i++) {
      final corner = corners[i];
      final before = corners[(i + corners.length - 1) % corners.length];
      final after = corners[(i + 1) % corners.length];
      final start = Offset.lerp(corner, before, share)!;
      i == 0
          ? path.moveTo(start.dx, start.dy)
          : path.lineTo(start.dx, start.dy);
      path.arcToPoint(
        Offset.lerp(corner, after, share)!,
        radius: Radius.circular(radius),
      );
    }
    return path..close();
  }

  /// A hexagon whose sides go a little in and out.
  Path _rough(List<Offset> corners) {
    final random = math.Random(_roughSeed);
    return Path()..addPolygon([
      for (var i = 0; i < corners.length; i++)
        for (var j = 0; j < _roughPoints; j++)
          Offset.lerp(
                corners[i],
                corners[(i + 1) % corners.length],
                j / _roughPoints,
              )! *
              (1 + _finish.roughness * (2 * random.nextDouble() - 1)),
    ], true);
  }

  void _drawShadows(Canvas canvas, Path shape, double size) {
    for (final shadow in _finish.shadows) {
      canvas.drawPath(
        shape.shift(shadow.offset * size),
        Paint()
          ..color = shadow.color
          ..maskFilter = _blur(shadow.blurRadius * size),
      );
    }
  }

  /// The lit and the shaded inner edge, and the shiny spots.
  void _drawShine(Canvas canvas, Path shape, double size, Color face) {
    final relief = _finish.relief;
    if (relief.depth == 0 && _finish.gloss.isEmpty) {
      return;
    }
    canvas
      ..save()
      ..clipPath(shape);
    final down = Offset(0, relief.depth * size);
    for (final (tint, shift) in [(relief.top, down), (relief.bottom, -down)]) {
      // All but the hexagon moved away from this edge.
      final rim = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromCircle(center: Offset.zero, radius: 2 * size))
        ..addPath(shape, shift);
      if (relief.depth > 0) {
        canvas.drawPath(rim, Paint()..color = tint.over(face));
      }
    }
    for (final spot in _finish.gloss) {
      canvas.drawOval(
        Rect.fromCenter(
          center: spot.center * size,
          width: 2 * spot.radiusX * size,
          height: 2 * spot.radiusY * size,
        ),
        Paint()..color = spot.color,
      );
    }
    canvas.restore();
  }

  static MaskFilter _blur(double radius) =>
      MaskFilter.blur(BlurStyle.normal, radius / 2);
}
