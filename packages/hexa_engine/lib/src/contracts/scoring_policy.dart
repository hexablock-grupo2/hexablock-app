import '../events/game_event.dart';
import '../shared/score.dart';

/// How a variant scores a turn (Strategy). The engine calls it after the
/// rules; the rules never score.
abstract interface class IScoringPolicy<TState> {
  /// The points earned by the turn that went from [before] to [after].
  Score score(
    TState before,
    TState after,
    List<GameEvent> events,
    Duration elapsed,
  );
}
