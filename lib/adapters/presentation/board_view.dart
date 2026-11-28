// Presentation contract for drawing any board (v0 model with deviation D5 of
// ADR-0003). Primitive types only, so the UI does not depend on engine types.

/// One cell as the renderer draws it.
final class CellView {
  const CellView({
    required this.q,
    required this.r,
    this.color,
    this.label,
    this.layers = const [],
  });

  /// Axial coordinates.
  final int q;
  final int r;

  /// Colour token (for example `blue`), or null for an empty cell.
  final String? color;

  /// Text drawn on the cell (for example a Hexa Merge number), or null.
  final String? label;

  /// Stacked colour tokens from bottom to top (Hexa Sort), empty otherwise.
  final List<String> layers;
}

/// Every cell of a board.
final class BoardView {
  const BoardView(this.cells);

  final List<CellView> cells;
}
