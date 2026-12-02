import 'package:hexa_engine/hexa_engine.dart';

import 'number_tile.dart';

/// A Hexa Merge game at one moment: only the board. Immutable.
final class MergeState implements IGameState<NumberTile> {
  const MergeState(this._board);

  final HexBoard<NumberTile> _board;

  @override
  HexBoard<NumberTile> board() => _board;
}
