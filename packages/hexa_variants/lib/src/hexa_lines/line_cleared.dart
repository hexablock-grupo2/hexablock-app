import 'package:hexa_engine/hexa_engine.dart';

/// One or more full lines were removed in the same turn (a combo when there
/// are several).
final class LineCleared extends GameEvent {
  LineCleared(Iterable<HexLine> lines, this.clearedCells)
    : lines = List.unmodifiable(lines);

  final List<HexLine> lines;

  /// How many cells were emptied. A cell shared by two lines counts once.
  final int clearedCells;

  @override
  String name() => 'line-cleared';
}
