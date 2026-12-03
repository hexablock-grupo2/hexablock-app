import '../events/game_event.dart';
import '../shared/score.dart';

/// How a variant scores a turn (Strategy). The engine calls it after the
/// rules; the rules never score.
///
/// A variant that gives no points has no scoring policy at all, instead of
/// one that always answers zero (see `GameVariantFactory.createScoring`).
abstract interface class IScoringPolicy<TState> {
  /// The points earned by the turn that went from [before] to [after].
  Score score(
    TState before,
    TState after,
    List<GameEvent> events,
    Duration elapsed,
  );
}
