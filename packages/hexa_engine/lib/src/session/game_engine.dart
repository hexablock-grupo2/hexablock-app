import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../capabilities/game_event_listener.dart';
import '../contracts/game_rules.dart';
import '../contracts/game_state.dart';
import '../contracts/scoring_policy.dart';
import '../events/game_event.dart';
import '../events/game_over.dart';
import '../events/move_was_rejected.dart';
import '../shared/game_outcome.dart';
import '../shared/score.dart';
import '../turn/game_snapshot.dart';
import '../turn/played_turn.dart';
import '../turn/rejection_reason.dart';
import 'play_stats.dart';

/// The single generic engine: it runs one turn of any variant.
///
/// The rules play the turn (validate, apply, resolve, evaluate), the scoring
/// policy scores it, and the engine notifies its listeners (Observer). It
/// keeps no game: it receives the current snapshot and returns the next one,
/// so the same engine works for every turn of a session.
///
/// Bounded generic: `TState extends IGameState<TCell>`, the same promise as
/// [IGameRules]: any state has a board, whatever the variant.
final class GameEngine<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
> {
  GameEngine(this._rules, this._scoring);

  final IGameRules<TCell, TMove, TState> _rules;
  final IScoringPolicy<TState> _scoring;
  final List<IGameEventListener> _listeners = [];

  /// The snapshot a new game starts from: the rules' initial state, no
  /// points, no moves and no undos.
  GameSnapshot<TState> start() => GameSnapshot(
    state: _rules.initialState(),
    score: Score.zero,
    outcome: GameOutcome.inProgress,
    moves: 0,
    undos: 0,
  );

  /// Plays [move] on [current]. Answers the scored turn, or why the rules
  /// rejected the move. [elapsed] is the time already played.
  ///
  /// Listeners hear every event of the turn, plus [GameOver] when the game
  /// ends, or [MoveWasRejected] when the move is rejected. They hear it
  /// before this method returns, so before the session keeps the new
  /// snapshot: a listener reacts to the event and does not read the session.
  @useResult
  Result<PlayedTurn<TState>, RejectionReason> play(
    GameSnapshot<TState> current,
    TMove move,
    Duration elapsed,
  ) {
    switch (_rules.playTurn(current.state, move, elapsed)) {
      case Failure(:final error):
        _notify([MoveWasRejected(error)]);
        return Failure(error);
      case Success(value: final turn):
        final events = [
          ...turn.events,
          if (turn.outcome != GameOutcome.inProgress) GameOver(turn.outcome),
        ];
        final moves = current.moves + 1;
        final points = _scoring.score(
          current.state,
          turn.state,
          events,
          PlayStats(moves: moves, elapsed: elapsed),
        );
        final played = PlayedTurn(
          GameSnapshot(
            state: turn.state,
            score: current.score.plus(points),
            outcome: turn.outcome,
            moves: moves,
            undos: current.undos,
          ),
          events,
        );
        _notify(events);
        return Success(played);
    }
  }

  /// Whether the rules allow [move] on [current], or why not. Nothing is
  /// played, so listeners hear nothing.
  @useResult
  Result<void, RejectionReason> check(
    GameSnapshot<TState> current,
    TMove move,
  ) => _rules.check(current.state, move);

  /// Adds [listener] to the ones notified of every event.
  void addListener(IGameEventListener listener) => _listeners.add(listener);

  void _notify(List<GameEvent> events) {
    for (final event in events) {
      for (final listener in _listeners) {
        listener.onEvent(event);
      }
    }
  }
}
