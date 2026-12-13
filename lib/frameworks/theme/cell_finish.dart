import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// How a theme finishes the cells of a board: their edge, shading and shape.
/// It is data only. The painter applies whatever is here, so it never needs to
/// know which theme is on. Lengths are in hexagon sizes; zero means "none".
@immutable
class CellFinish {
  const CellFinish({
    required this.edgeWidth,
    double? stackedEdgeWidth,
    this.faceTint = Tint.none,
    this.edgeTint = Tint.none,
    this.markInk = const Color(0xFF000000),
    this.labelInk = const Color(0xFF000000),
    this.inkFollowsEdge = false,
    this.markSize = 0.34,
    this.cornerRadius = 0,
    this.roughness = 0,
    this.shadows = const [],
    this.glow = 0,
    this.relief = CellRelief.none,
    this.gloss = const [],
    this.pixelBlocks = 0,
    this.blockDigits = false,
    this.showMarks = false,
  }) : stackedEdgeWidth = stackedEdgeWidth ?? edgeWidth;

  final double edgeWidth;

  /// The edge width of the chips inside a pile.
  final double stackedEdgeWidth;

  /// What the colour of the cell becomes inside, and on its edge.
  final Tint faceTint;
  final Tint edgeTint;

  final Color markInk;
  final Color labelInk;

  /// Whether marks and labels take the colour of the edge, not their ink.
  final bool inkFollowsEdge;
  final double markSize;

  /// How round the corners are.
  final double cornerRadius;

  /// How uneven the edge is, like cut paper.
  final double roughness;
  final List<Shadow> shadows;

  /// How far the edge glows.
  final double glow;
  final CellRelief relief;
  final List<GlossSpot> gloss;

  /// How many square blocks go from the middle of a cell to a corner.
  final int pixelBlocks;

  /// Whether labels are drawn in blocks too.
  final bool blockDigits;

  /// Whether coloured cells without labels draw an extra symbol in the middle.
  final bool showMarks;

  /// Whether it is only a colour and an edge, which is quick to draw.
  bool get isPlain =>
      cornerRadius == 0 &&
      roughness == 0 &&
      shadows.isEmpty &&
      glow == 0 &&
      relief.depth == 0 &&
      gloss.isEmpty &&
      pixelBlocks == 0;

  /// How far a cell is drawn from its middle: its own size, and what its glow
  /// and its shadows need around it.
  double get reach => [
    1 + 1.5 * glow,
    for (final shadow in shadows)
      1 + shadow.offset.distance + 1.5 * shadow.blurRadius,
  ].reduce(math.max);

  /// The inside of a cell of colour [base].
  Color faceOf(Color base) => faceTint.over(base);

  /// The edge of a cell of colour [base].
  Color edgeOf(Color base) => edgeTint.over(base);

  /// The mark on a cell of colour [base].
  Color markOn(Color base) => inkFollowsEdge ? edgeOf(base) : markInk;

  /// The label on a cell of colour [base].
  Color labelOn(Color base) => inkFollowsEdge ? edgeOf(base) : labelInk;
}

/// A [color] mixed into another one: [amount] 0 changes nothing, 1 replaces it.
@immutable
class Tint {
  const Tint(this.color, this.amount);

  static const Tint none = Tint(Color(0xFFFFFFFF), 0);

  final Color color;
  final double amount;

  Color over(Color base) => Color.lerp(base, color, amount)!;
}

/// A lit inner edge at the top of a cell and a shaded one at the bottom.
@immutable
class CellRelief {
  const CellRelief({
    required this.depth,
    required this.top,
    required this.bottom,
  });

  static const CellRelief none = CellRelief(
    depth: 0,
    top: Tint.none,
    bottom: Tint.none,
  );

  final double depth;
  final Tint top;
  final Tint bottom;
}

/// A shiny oval spot on a cell, placed from the middle of the cell.
@immutable
class GlossSpot {
  const GlossSpot({
    required this.center,
    required this.radiusX,
    required this.radiusY,
    required this.color,
  });

  final Offset center;
  final double radiusX;
  final double radiusY;
  final Color color;
}
