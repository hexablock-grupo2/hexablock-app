import 'package:material_ui/material_ui.dart';

import '../theme/board_cues.dart';
import 'hex_layout.dart';

/// Outlines the cells of a dragged piece: with a solid line when it fits and a
/// dashed one when it does not, so colour is never the only difference.
class OutlinePainter extends CustomPainter {
  const OutlinePainter({
    required this.centers,
    required this.cellSize,
    required this.fits,
    required this.cues,
    this.filled = true,
  });

  /// Sizes of the outline, in hexagon sizes.
  static const double _radius = 0.82;
  static const double _width = 0.19;

  /// How much of each side, from each corner, a dashed line draws.
  static const double _dash = 0.31;

  static const double _fillOpacity = 0.4;

  /// From the side of a hexagon to its corner, for each step away from it.
  static const double _cornerPerSide = 1 / 0.866;

  /// The middle of each cell.
  final List<Offset> centers;

  /// Size of the hexagons of the board, in pixels.
  final double cellSize;

  final bool fits;
  final BoardCues cues;

  /// Whether the cells are tinted inside the line.
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    if (filled) {
      final fill = fits ? cues.fitsFill : cues.refusedFill;
      final tint = Paint()
        ..color = fill.withValues(alpha: fill.a * _fillOpacity);
      for (final center in centers) {
        canvas.drawPath(_hexagon(center, _fillRadius), tint);
      }
    }
    final edge = _line(cues.outlineEdge, _width + 2 * cues.outlineEdgeWidth);
    final line = _line(fits ? cues.fits : cues.refused, _width);
    for (final center in centers) {
      final path = fits ? _hexagon(center, _radius) : _corners(center);
      canvas
        ..drawPath(path, edge)
        ..drawPath(path, line);
    }
  }

  /// The tint of a dashed outline ends inside the line, so its gaps stay empty.
  double get _fillRadius => fits
      ? _radius
      : _radius - (_width / 2 + cues.outlineEdgeWidth) * _cornerPerSide;

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width * cellSize
    ..strokeJoin = StrokeJoin.round;

  List<Offset> _cornersOf(Offset center, double radius) =>
      HexLayout(size: radius * cellSize, origin: center).cornersOf(0, 0);

  Path _hexagon(Offset center, double radius) =>
      Path()..addPolygon(_cornersOf(center, radius), true);

  /// Only the corners of the hexagon: the middle of each side is a gap.
  Path _corners(Offset center) {
    final corners = _cornersOf(center, _radius);
    final path = Path();
    for (var i = 0; i < corners.length; i++) {
      final corner = corners[i];
      final before = corners[(i + 5) % 6];
      final after = corners[(i + 1) % 6];
      path.addPolygon([
        Offset.lerp(corner, before, _dash)!,
        corner,
        Offset.lerp(corner, after, _dash)!,
      ], false);
    }
    return path;
  }

  /// A new one is made only when the piece moves.
  @override
  bool shouldRepaint(OutlinePainter oldDelegate) => true;
}
