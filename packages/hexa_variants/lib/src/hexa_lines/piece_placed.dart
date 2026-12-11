import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/tile_color.dart';

/// A piece was placed and filled [cells] cells.
final class PiecePlaced extends GameEvent {
  const PiecePlaced(
    this.cells, {
    this.at = const [],
    this.color = const Optional.empty(),
  });

  final int cells;

  /// The cells it filled. The board after the turn does not show them when
  /// the piece completed a line.
  final List<HexCoord> at;

  /// The colour they took.
  final Optional<TileColor> color;

  @override
  String name() => 'piece-placed';
}
