import 'package:hexa_engine/hexa_engine.dart';

import '../shared/tile_color.dart';
import 'colored_piece.dart';

/// A Hexa Lines game at one moment. Immutable.
final class LinesState implements IGameState<TileColor> {
  LinesState(this._board, Iterable<ColoredPiece> tray, {required this.streak})
    : tray = List.unmodifiable(tray);

  final HexBoard<TileColor> _board;

  /// The pieces still offered. A placed piece leaves the list, so the tray
  /// shrinks until it is refilled.
  final List<ColoredPiece> tray;

  /// How many turns in a row, up to this one, cleared at least one line.
  final int streak;

  @override
  HexBoard<TileColor> board() => _board;
}
