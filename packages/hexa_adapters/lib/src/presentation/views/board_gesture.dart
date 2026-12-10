import 'package:meta/meta.dart';

/// What the player did on the game screen, before it becomes a move. The
/// variant's gesture mapper decides which gestures are moves.
@immutable
sealed class BoardGesture {
  const BoardGesture();
}

/// A tap on the cell at axial (q, r).
final class TapCell extends BoardGesture {
  const TapCell(this.q, this.r);

  final int q;
  final int r;

  @override
  bool operator ==(Object other) =>
      other is TapCell && other.q == q && other.r == r;

  @override
  int get hashCode => Object.hash(q, r);
}

/// The tray item at [trayIndex] dropped on the board.
///
/// (q, r) is the board cell where the item's anchor lands. The anchor is
/// the (0, 0) cell of the item's shape, as in the engine's `Piece`.
final class PlaceTrayItem extends BoardGesture {
  const PlaceTrayItem(this.trayIndex, this.q, this.r);

  final int trayIndex;
  final int q;
  final int r;

  @override
  bool operator ==(Object other) =>
      other is PlaceTrayItem &&
      other.trayIndex == trayIndex &&
      other.q == q &&
      other.r == r;

  @override
  int get hashCode => Object.hash(trayIndex, q, r);
}

/// A swipe on the board.
///
/// [angleRadians] is in screen coordinates (y points down, 0 is east) on a
/// pointy-top grid: south-east is 60 degrees, south-west 120, west 180,
/// north-west 240 and north-east 300.
final class Swipe extends BoardGesture {
  const Swipe(this.angleRadians);

  final double angleRadians;

  @override
  bool operator ==(Object other) =>
      other is Swipe && other.angleRadians == angleRadians;

  @override
  int get hashCode => angleRadians.hashCode;
}

/// A rotation of the tray item at [trayIndex].
final class RotateTrayItem extends BoardGesture {
  const RotateTrayItem(this.trayIndex, {required this.clockwise});

  final int trayIndex;
  final bool clockwise;

  @override
  bool operator ==(Object other) =>
      other is RotateTrayItem &&
      other.trayIndex == trayIndex &&
      other.clockwise == clockwise;

  @override
  int get hashCode => Object.hash(trayIndex, clockwise);
}
