import 'hex_coord.dart';

/// The shape of a piece: the cells it covers, relative to an anchor at the
/// origin. Immutable: rotating returns a new piece.
final class Piece {
  /// Throws [ArgumentError] when [offsets] is empty: a piece covers at least
  /// one cell.
  factory Piece(Iterable<HexCoord> offsets) {
    final cells = Set<HexCoord>.unmodifiable(offsets);
    if (cells.isEmpty) {
      throw ArgumentError.value(offsets, 'offsets', 'must not be empty');
    }
    return Piece._(cells);
  }

  Piece._(this._offsets);

  final Set<HexCoord> _offsets;

  /// This piece turned around its anchor by [steps] turns of 60 degrees,
  /// clockwise. A negative [steps] turns counterclockwise.
  Piece rotated60(int steps) => Piece._(
    Set.unmodifiable(_offsets.map((o) => o.rotated60(HexCoord.origin, steps))),
  );

  /// The board cells the piece covers with its anchor on [anchor], ordered
  /// by row (r) and then by column (q).
  List<HexCoord> placedAt(HexCoord anchor) {
    final placed = [
      for (final offset in _offsets)
        HexCoord(anchor.q + offset.q, anchor.r + offset.r),
    ]..sort((a, b) => a.r != b.r ? a.r.compareTo(b.r) : a.q.compareTo(b.q));
    return List.unmodifiable(placed);
  }

  @override
  bool operator ==(Object other) =>
      other is Piece &&
      other._offsets.length == _offsets.length &&
      other._offsets.containsAll(_offsets);

  @override
  int get hashCode => Object.hashAllUnordered(_offsets);

  @override
  String toString() => 'Piece($_offsets)';
}
