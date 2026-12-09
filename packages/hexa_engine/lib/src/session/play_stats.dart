/// How a game has been played so far: used to score a turn.
final class PlayStats {
  const PlayStats({required this.moves, required this.elapsed});

  /// Every move, undo and redo.
  final int moves;

  /// The time played, without the pauses.
  final Duration elapsed;
}
