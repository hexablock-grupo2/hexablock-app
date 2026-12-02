import '../events/game_event.dart';
import '../shared/game_outcome.dart';

/// What the rules return for an accepted move: the state after the whole
/// turn, everything that happened, and the verdict.
final class ResolvedTurn<TState> {
  ResolvedTurn(this.state, Iterable<GameEvent> events, this.outcome)
    : events = List.unmodifiable(events);

  final TState state;
  final List<GameEvent> events;
  final GameOutcome outcome;
}
