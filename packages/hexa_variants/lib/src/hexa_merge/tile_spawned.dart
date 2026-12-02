import 'package:hexa_engine/hexa_engine.dart';

/// A new tile with [value] appeared at [at] after a slide.
final class TileSpawned extends GameEvent {
  const TileSpawned(this.at, this.value);

  final HexCoord at;
  final int value;

  @override
  String name() => 'tile-spawned';
}
