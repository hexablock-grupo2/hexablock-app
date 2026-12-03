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
import '../turn/resolved_turn.dart';

/// The single generic engine: it runs one turn of any variant.
///
/// The rules play the turn (validate, apply, resolve, evaluate), the scoring
/// policy scores it when the variant gives points, and the engine notifies
/// its listeners (Observer). It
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

  /// Empty when the variant gives no points.
  final Optional<IScoringPolicy<TState>> _scoring;
  final List<IGameEventListener> _listeners = [];

  /// The snapshot a new game starts from: the rules' initial state, no
  /// points yet (and no score at all if the variant gives no points), no
  /// moves and no undos.
  GameSnapshot<TState> start() => GameSnapshot(
    state: _rules.initialState(),
    score: switch (_scoring) {
      Present() => const Optional.of(Score.zero),
      Empty() => const Optional.empty(),
    },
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
        final played = PlayedTurn(
          GameSnapshot(
            state: turn.state,
            score: _scoreAfter(current, turn, elapsed),
            outcome: turn.outcome,
            moves: current.moves + 1,
            undos: current.undos,
          ),
          events,
        );
        _notify(events);
        return Success(played);
    }
  }

  /// The points after [turn]: the points so far plus the turn's, or empty
  /// when the variant gives no points.
  Optional<Score> _scoreAfter(
    GameSnapshot<TState> current,
    ResolvedTurn<TState> turn,
    Duration elapsed,
  ) {
    switch (_scoring) {
      case Empty():
        return const Optional.empty();
      case Present(value: final policy):
        final points = policy.score(
          current.state,
          turn.state,
          turn.events,
          elapsed,
        );
        return Optional.of(switch (current.score) {
          Present(value: final soFar) => soFar.plus(points),
          Empty() => points,
        });
    }
  }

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
