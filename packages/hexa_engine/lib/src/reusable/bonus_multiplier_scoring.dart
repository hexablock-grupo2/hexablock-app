import '../contracts/scoring_policy.dart';
import '../events/game_event.dart';
import '../session/play_stats.dart';
import '../shared/score.dart';

/// Multiplies the points of any scoring policy (Decorator), without touching
/// that policy: for example, a double-points event.
///
/// It is the "different scoring policy" variation of §3.1: one new class
/// and one line in the composition root, nothing else changes.
final class BonusMultiplierScoring<TState> implements IScoringPolicy<TState> {
  /// Throws [ArgumentError] when [_multiplier] is below 1.
  BonusMultiplierScoring(this._inner, this._multiplier) {
    if (_multiplier < 1) {
      throw ArgumentError.value(
        _multiplier,
        'multiplier',
        'must be at least 1',
      );
    }
  }

  final IScoringPolicy<TState> _inner;
  final int _multiplier;

  @override
  Score score(
    TState before,
    TState after,
    List<GameEvent> events,
    PlayStats stats,
  ) => Score(_inner.score(before, after, events, stats).points * _multiplier);
}
