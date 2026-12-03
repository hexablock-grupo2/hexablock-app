import 'package:hexa_engine/hexa_engine.dart';

/// The only move of Hexa Lines: put the tray piece at [trayIndex] on the
/// board, with its anchor on [anchor].
final class PlacePiece {
  const PlacePiece(this.trayIndex, this.anchor);

  final int trayIndex;
  final HexCoord anchor;

  @override
  bool operator ==(Object other) =>
      other is PlacePiece &&
      other.trayIndex == trayIndex &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(trayIndex, anchor);

  @override
  String toString() => 'PlacePiece($trayIndex, $anchor)';
}
