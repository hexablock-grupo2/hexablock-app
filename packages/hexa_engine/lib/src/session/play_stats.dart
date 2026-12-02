/// How a finished game was played: used to award stars.
final class PlayStats {
  const PlayStats({required this.moves, required this.elapsed});

  final int moves;
  final Duration elapsed;
}
