import '../events/game_event.dart';
import 'game_snapshot.dart';

/// What the engine returns for an accepted move: the game after the turn,
/// already scored, and everything that happened.
final class PlayedTurn<TState> {
  PlayedTurn(this.snapshot, Iterable<GameEvent> events)
    : events = List.unmodifiable(events);

  final GameSnapshot<TState> snapshot;
  final List<GameEvent> events;
}
