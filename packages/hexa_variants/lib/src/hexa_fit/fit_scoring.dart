import 'package:hexa_engine/hexa_engine.dart';

import 'fit_state.dart';
import 'star_thresholds.dart';

/// How Hexa Fit scores a level (§1.2, team formula R5), all at once when the
/// figure is covered:
///
/// - 1000 points for finishing;
/// - 500 for finishing within the level's moves, plus up to 400 for the
///   moves left;
/// - 500 for finishing within the level's time, plus up to 400 for the time
///   left.
///
/// The extra points never add up to a whole goal, so each goal is worth one
/// star ([starLimits]) and two players with the same stars can still be told
/// apart on the leaderboard.
///
/// Placing, removing, turning, undoing and redoing a piece are all moves.
/// Paused time does not count.
final class FitScoring implements IScoringPolicy<FitState> {
  const FitScoring(this._thresholds);

  static const int _finished = 1000;
  static const int _goal = 500;
  static const int _mostExtra = 400;

  /// The points of one, two and three stars: the level finished, with one of
  /// the two goals, and with both.
  static const List<Score> starLimits = [
    Score(_finished),
    Score(_finished + _goal),
    Score(_finished + 2 * _goal),
  ];

  final StarThresholds _thresholds;

  @override
  Score score(
    FitState before,
    FitState after,
    List<GameEvent> events,
    PlayStats stats,
  ) {
    if (events.whereType<GameOver>().isEmpty) {
      return Score.zero;
    }
    final moves = _goalPoints(stats.moves, _thresholds.maxMoves);
    final time = _goalPoints(
      stats.elapsed.inMilliseconds,
      _thresholds.maxTime.inMilliseconds,
    );
    return Score(_finished + moves + time);
  }

  /// The points of a goal: nothing over the [limit], more the less of it was
  /// [used].
  static int _goalPoints(int used, int limit) =>
      used > limit ? 0 : _goal + _mostExtra * (limit - used) ~/ limit;
}
