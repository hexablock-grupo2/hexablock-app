import 'package:hexa_engine/hexa_engine.dart';

import '../shared/tile_color.dart';

/// The stack at [at] gathered ten chips of [color] on top: they left the
/// board and one goal was met.
final class StackCompleted extends GameEvent {
  const StackCompleted(this.at, this.color);

  final HexCoord at;
  final TileColor color;

  @override
  String name() => 'stack-completed';
}
