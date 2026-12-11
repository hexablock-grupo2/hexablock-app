import 'dart:math' as math;
import 'dart:ui';

/// Pointy-top axial <-> pixel geometry (ADR-0005). The domain never sees
/// pixels; only the renderer and the gesture code use this class.
///
/// Formulas from Red Blob Games, "Hexagonal Grids":
/// https://www.redblobgames.com/grids/hexagons/#hex-to-pixel
class HexLayout {
  const HexLayout({required this.size, this.origin = Offset.zero});

  /// Largest layout whose hexagons fit inside [box], centred in it.
  ///
  /// It fits the bounding box of [cells], so a figure that is far from the
  /// axial origin (Hexa Fit goes up to q = 8 and r = 8) is still drawn
  /// completely.
  ///
  /// [extraTop] keeps that much room, in hexagon sizes, above the top row for
  /// things drawn above the cells, such as a pile of chips.
  factory HexLayout.fitting(
    Iterable<(int, int)> cells,
    Size box, {
    double extraTop = 0,
  }) {
    if (cells.isEmpty || box.isEmpty) {
      return const HexLayout(size: 0);
    }
    final tight = _boundsOf(cells);
    final bounds = Rect.fromLTRB(
      tight.left,
      tight.top - extraTop,
      tight.right,
      tight.bottom,
    );
    final size = math.min(box.width / bounds.width, box.height / bounds.height);
    return HexLayout(
      size: size,
      origin: box.center(Offset.zero) - bounds.center * size,
    );
  }

  /// The layout with hexagons of this [size] where [cells] stand [on] a point:
  /// it is in the middle of their bottom edge.
  factory HexLayout.standing(
    Iterable<(int, int)> cells, {
    required double size,
    required Offset on,
  }) =>
      HexLayout(size: size, origin: on - _boundsOf(cells).bottomCenter * size);

  /// The box around [cells], in hexagon sizes.
  static Rect _boundsOf(Iterable<(int, int)> cells) {
    const unit = HexLayout(size: 1);
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final (q, r) in cells) {
      final center = unit.centerOf(q, r);
      minX = math.min(minX, center.dx - _halfWidthPerSize);
      maxX = math.max(maxX, center.dx + _halfWidthPerSize);
      minY = math.min(minY, center.dy - 1);
      maxY = math.max(maxY, center.dy + 1);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static final double _sqrt3 = math.sqrt(3);
  static final double _halfWidthPerSize = _sqrt3 / 2;

  /// Distance from a hexagon's centre to any corner, in logical pixels.
  final double size;

  /// Pixel position of the hexagon (0, 0).
  final Offset origin;

  /// Pixel centre of the hexagon at axial ([q], [r]).
  Offset centerOf(int q, int r) => pointAt(q.toDouble(), r.toDouble());

  /// Pixel position of any axial point, also one between two hexagons.
  Offset pointAt(double q, double r) =>
      origin + Offset(size * (_sqrt3 * q + _sqrt3 / 2 * r), size * 1.5 * r);

  /// Axial coordinates of the hexagon that contains [point] (pixel to hex
  /// plus cube rounding, Red Blob Games "Hexagonal Grids", sections
  /// "Pixel to Hex" and "Rounding to the nearest hex").
  (int, int) hexAt(Offset point) {
    if (size <= 0) {
      return (0, 0);
    }
    final local = (point - origin) / size;
    final qf = _sqrt3 / 3 * local.dx - 1 / 3 * local.dy;
    final rf = 2 / 3 * local.dy;
    final sf = -qf - rf;
    var q = qf.round();
    var r = rf.round();
    final s = sf.round();
    final dq = (q - qf).abs();
    final dr = (r - rf).abs();
    final ds = (s - sf).abs();
    if (dq > dr && dq > ds) {
      q = -r - s;
    } else if (dr > ds) {
      r = -q - s;
    }
    return (q, r);
  }

  /// The six corners of the hexagon at ([q], [r]), shrunk by [inset] pixels.
  List<Offset> cornersOf(int q, int r, {double inset = 0}) {
    final center = centerOf(q, r);
    final radius = math.max(0, size - inset);
    return [
      for (var i = 0; i < 6; i++)
        center +
            Offset.fromDirection(
              math.pi / 180 * (60 * i - 30),
              radius.toDouble(),
            ),
    ];
  }
}
