import 'package:hexa_engine/hexa_engine.dart';

import '../shared/tile_color.dart';

/// The top [count] chips of [color] moved from the stack at [from] onto the
/// stack at [into].
final class StackMerged extends GameEvent {
  const StackMerged(this.from, this.into, this.color, this.count);

  final HexCoord from;
  final HexCoord into;
  final TileColor color;
  final int count;

  @override
  String name() => 'stack-merged';
}
