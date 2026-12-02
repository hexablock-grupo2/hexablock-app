import 'package:hexa_engine/hexa_engine.dart';

/// Two equal tiles merged into one with [value], at [at].
final class TileMerged extends GameEvent {
  const TileMerged(this.at, this.value);

  final HexCoord at;
  final int value;

  @override
  String name() => 'tile-merged';
}
