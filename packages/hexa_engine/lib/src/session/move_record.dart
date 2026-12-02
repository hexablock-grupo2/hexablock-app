import '../turn/game_snapshot.dart';

/// One played move with the game before and after it: what undo and redo go
/// back and forth between.
final class MoveRecord<TMove, TState> {
  const MoveRecord(this.move, this.before, this.after);

  final TMove move;
  final GameSnapshot<TState> before;
  final GameSnapshot<TState> after;
}
