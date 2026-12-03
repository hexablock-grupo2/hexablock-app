import 'package:hexa_engine/hexa_engine.dart';

/// A piece was placed and filled [cells] cells.
final class PiecePlaced extends GameEvent {
  const PiecePlaced(this.cells);

  final int cells;

  @override
  String name() => 'piece-placed';
}
