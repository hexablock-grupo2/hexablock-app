import 'package:material_ui/material_ui.dart';

/// The colours of what guides the player over the board: the outline of a
/// dragged piece, the idle hint and the floating points.
@immutable
class BoardCues {
  const BoardCues({
    required this.fits,
    required this.fitsFill,
    required this.refused,
    required this.refusedFill,
    required this.outlineEdge,
    this.outlineEdgeWidth = 0.035,
    required this.hint,
    required this.hintFill,
    required this.hintEdge,
    required this.points,
    required this.pointsEdge,
  });

  /// The outline of a piece that fits, and the see-through fill inside it.
  final Color fits;
  final Color fitsFill;

  /// The same for a piece that does not fit.
  final Color refused;
  final Color refusedFill;

  /// The dark line around both outlines, and its width in hexagon sizes.
  final Color outlineEdge;
  final double outlineEdgeWidth;

  final Color hint;
  final Color hintFill;
  final Color hintEdge;

  final Color points;
  final Color pointsEdge;
}
