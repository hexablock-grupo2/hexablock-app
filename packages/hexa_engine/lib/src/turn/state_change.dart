import '../events/game_event.dart';

/// What one step of a turn produced: the new state and what happened.
final class StateChange<TState> {
  StateChange(this.state, [Iterable<GameEvent> events = const []])
    : events = List.unmodifiable(events);

  final TState state;
  final List<GameEvent> events;
}
