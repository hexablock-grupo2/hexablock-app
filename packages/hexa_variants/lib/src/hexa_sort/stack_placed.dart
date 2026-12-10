import 'package:hexa_engine/hexa_engine.dart';

/// A stack was placed on the board at [at].
final class StackPlaced extends GameEvent {
  const StackPlaced(this.at);

  final HexCoord at;

  @override
  String name() => 'stack-placed';
}
