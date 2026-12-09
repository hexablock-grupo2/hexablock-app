import '../events/game_event.dart';
import '../session/play_stats.dart';
import '../shared/score.dart';

/// How a variant scores a turn (Strategy). The engine calls it after the
/// rules; the rules never score.
abstract interface class IScoringPolicy<TState> {
  /// The points earned by the turn that went from [before] to [after].
  ///
  /// [events] are the turn's, with `GameOver` at the end when the turn ended
  /// the game. [stats] count the moves and the time up to this turn, this
  /// turn included.
  Score score(
    TState before,
    TState after,
    List<GameEvent> events,
    PlayStats stats,
  );
}
