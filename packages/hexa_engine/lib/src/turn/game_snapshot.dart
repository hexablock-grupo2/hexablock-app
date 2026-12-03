import 'package:hexa_common/hexa_common.dart';

import '../shared/game_outcome.dart';
import '../shared/score.dart';

/// A photo of a game at one moment: the state, the score, the verdict, how
/// many moves the player made and how many times they undid. Immutable.
///
/// It is what undo and redo go back to (Memento) and what "continue game"
/// saves.
final class GameSnapshot<TState> {
  const GameSnapshot({
    required this.state,
    required this.score,
    required this.outcome,
    required this.moves,
    required this.undos,
  });

  final TState state;

  /// The points so far, or empty when the variant gives no points.
  final Optional<Score> score;

  final GameOutcome outcome;

  /// Every move, undo and redo: undoing is not free.
  final int moves;

  /// How many times the player undid in this game. It travels with the
  /// photo, so "continue game" does not give the undos back.
  final int undos;
}
