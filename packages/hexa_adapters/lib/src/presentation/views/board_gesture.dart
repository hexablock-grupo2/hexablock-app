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
}

/// The tray item at [trayIndex] dropped with its anchor on cell (q, r).
final class PlaceTrayItem extends BoardGesture {
  const PlaceTrayItem(this.trayIndex, this.q, this.r);

  final int trayIndex;
  final int q;
  final int r;
}

/// A swipe on the board.
///
/// [angleRadians] is in screen coordinates (y points down, 0 is east) on a
/// pointy-top grid: south-east is 60 degrees, south-west 120, west 180,
/// north-west 240 and north-east 300.
final class Swipe extends BoardGesture {
  const Swipe(this.angleRadians);

  final double angleRadians;
}

/// A rotation of the tray item at [trayIndex].
final class RotateTrayItem extends BoardGesture {
  const RotateTrayItem(this.trayIndex, {required this.clockwise});

  final int trayIndex;
  final bool clockwise;
}
