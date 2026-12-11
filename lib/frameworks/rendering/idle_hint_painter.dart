import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/board_cues.dart';
import 'hex_layout.dart';

/// Draws the idle hint over the board: a hollow glowing hexagon on each cell
/// to play, and an arrow outside the board for each swipe that moves something.
/// None of it looks like the outline of a dragged piece: that one is a thick
/// line at the size of the cell, this one a thin line well inside it.
class IdleHintPainter extends CustomPainter {
  const IdleHintPainter({
    required this.glow,
    required this.swipes,
    required this.layout,
    required this.cells,
    required this.cues,
    required this.opacity,
    required this.progress,
    required this.calm,
  });

  /// Sizes of the glowing hexagon, in hexagon sizes.
  static const double _radius = 0.74;
  static const double _lineWidth = 0.1;
  static const double _edgeWidth = 0.2;
  static const double _haloWidth = 0.34;
  static const double _haloOpacity = 0.3;

  /// The arrow, in hexagon sizes, pointing along the x axis.
  static const double _arrowBack = -0.25;
  static const double _arrowFront = 0.18;
  static const double _arrowHead = 0.25;
  static const double _arrowEdgeWidth = 0.29;
  static const double _arrowWidth = 0.14;

  /// How far outside the cells that reach farthest an arrow is, and how close
  /// to the edge of the board it may be.
  static const double _arrowGap = 1;
  static const double _arrowMargin = 0.6;

  /// How far an arrow moves towards where it points, in hexagon sizes: the
  /// sides of the board are nearer to the edge than its corners.
  static const double _bumpSide = 0.1;
  static const double _bumpCorner = 0.2;

  /// The cells to light, as axial (q, r).
  final List<(int, int)> glow;

  /// The six directions, 0 to 5, as in `Swipe.sixth`.
  final List<int> swipes;

  /// Where the cells are on the board's canvas.
  final HexLayout layout;

  /// Every cell of the board: the arrows go outside them.
  final List<(int, int)> cells;

  final BoardCues cues;

  /// How much of the hint is seen, from 0 to 1.
  final double opacity;

  /// How far the hint has got, from 0 to 1.
  final double progress;

  /// Whether the player asked the phone to remove animations: nothing moves.
  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (q, r) in glow) {
      _drawGlow(canvas, layout.centerOf(q, r));
    }
    final centers = [for (final (q, r) in cells) layout.centerOf(q, r)];
    for (final direction in swipes) {
      _drawArrow(canvas, size, centers, direction);
    }
  }

  void _drawGlow(Canvas canvas, Offset center) {
    final path = Path()
      ..addPolygon(
        HexLayout(size: _radius * layout.size, origin: center).cornersOf(0, 0),
        true,
      );
    canvas
      ..drawPath(path, _line(cues.hintEdge, _edgeWidth))
      ..drawPath(path, _fill(cues.hintFill))
      ..drawPath(path, _line(cues.hint, _haloWidth, share: _haloOpacity))
      ..drawPath(path, _line(cues.hint, _lineWidth));
  }

  void _drawArrow(
    Canvas canvas,
    Size size,
    List<Offset> centers,
    int direction,
  ) {
    final angle = direction * math.pi / 3;
    final way = Offset.fromDirection(angle);
    final spot = _arrowSpot(size, centers, way) + way * _bumpOf(direction);
    final path = Path()
      ..moveTo(_arrowBack, 0)
      ..lineTo(_arrowFront, 0)
      ..moveTo(_arrowFront - _arrowHead, -_arrowHead)
      ..lineTo(_arrowFront, 0)
      ..lineTo(_arrowFront - _arrowHead, _arrowHead);
    canvas
      ..save()
      ..translate(spot.dx, spot.dy)
      ..rotate(angle)
      ..scale(layout.size)
      ..drawPath(path, _arrowLine(cues.hintEdge, _arrowEdgeWidth))
      ..drawPath(path, _arrowLine(cues.hint, _arrowWidth))
      ..restore();
  }

  /// Just outside the cells that reach farthest [way], but inside the canvas:
  /// where the board has no room around it, the arrow is over its edge.
  Offset _arrowSpot(Size size, List<Offset> centers, Offset way) {
    if (centers.isEmpty) {
      return size.center(Offset.zero);
    }
    final middle = Rect.fromPoints(
      centers.reduce(
        (a, b) => Offset(math.min(a.dx, b.dx), math.min(a.dy, b.dy)),
      ),
      centers.reduce(
        (a, b) => Offset(math.max(a.dx, b.dx), math.max(a.dy, b.dy)),
      ),
    ).center;
    final reach = centers
        .map(
          (center) =>
              (center - middle).dx * way.dx + (center - middle).dy * way.dy,
        )
        .reduce(math.max);
    final spot = middle + way * (reach + _arrowGap * layout.size);
    final room = Offset.zero & size;
    final inner = room.deflate(_arrowMargin * layout.size);
    if (inner.width <= 0 || inner.height <= 0) {
      return spot;
    }
    return Offset(
      spot.dx.clamp(inner.left, inner.right),
      spot.dy.clamp(inner.top, inner.bottom),
    );
  }

  /// How far the arrow of [direction] is moved towards where it points: two
  /// short pushes, which calm leaves out.
  double _bumpOf(int direction) {
    if (calm) {
      return 0;
    }
    const times = [0.0, 0.16, 0.32, 0.46, 0.62, 0.76, 1.0];
    const bumps = [0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0];
    final reach = direction % 3 == 0 ? _bumpSide : _bumpCorner;
    for (var i = 1; i < times.length; i++) {
      if (progress <= times[i]) {
        final share = (progress - times[i - 1]) / (times[i] - times[i - 1]);
        return reach *
            layout.size *
            (bumps[i - 1] + (bumps[i] - bumps[i - 1]) * share);
      }
    }
    return 0;
  }

  Color _faded(Color color, [double share = 1]) =>
      color.withValues(alpha: color.a * opacity * share);

  Paint _fill(Color color) => Paint()..color = _faded(color);

  Paint _line(Color color, double width, {double share = 1}) => Paint()
    ..color = _faded(color, share)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width * layout.size
    ..strokeJoin = StrokeJoin.round;

  /// An arrow is drawn in hexagon sizes, so its line is too.
  Paint _arrowLine(Color color, double width) => Paint()
    ..color = _faded(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(IdleHintPainter oldDelegate) => true;
}
