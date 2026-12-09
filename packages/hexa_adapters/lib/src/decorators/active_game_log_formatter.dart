import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// Writes a game as one line of the log: moves, score, outcome and the
/// occupied cells of the board.
///
/// [LoggingDecorator] uses it as `describeResponse` for the game use cases,
/// so the log shows the board after every move, for any variant: the board
/// before a move is the one in the line above. A cell is written with its
/// `toString`.
final class ActiveGameLogFormatter<
  TCell extends Object,
  TState extends IGameState<TCell>
> {
  const ActiveGameLogFormatter();

  /// For example: `moves 3, score 12, inProgress, board (0, 0)=2 (1, -1)=4`.
  String format(ActiveGameResponse<TState> response) {
    final snapshot = response.snapshot;
    final score = switch (snapshot.score) {
      Present(:final value) => '${value.points}',
      Empty() => 'none',
    };
    return 'moves ${snapshot.moves}, score $score, '
        '${snapshot.outcome.name}, board ${_board(snapshot.state.board())}';
  }

  String _board(HexBoard<TCell> board) {
    final cells = <String>[];
    final coords = board.cells();
    while (coords.hasNext()) {
      if (coords.next() case Present(value: final coord)) {
        if (board.cellAt(coord) case Present(value: final cell)) {
          cells.add('(${coord.q}, ${coord.r})=$cell');
        }
      }
    }
    return cells.isEmpty ? 'empty' : cells.join(' ');
  }
}
