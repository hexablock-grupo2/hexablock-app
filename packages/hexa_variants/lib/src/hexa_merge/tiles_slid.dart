import 'package:hexa_engine/hexa_engine.dart';

/// The tiles slid: where each one was and where it ended, also the ones that
/// stayed. Two tiles that merged end on the same cell.
final class TilesSlid extends GameEvent {
  TilesSlid(Iterable<CellSlide> moves) : moves = List.unmodifiable(moves);

  final List<CellSlide> moves;

  @override
  String name() => 'tiles-slid';
}
