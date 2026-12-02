import '../session/play_stats.dart';

/// How many stars a finished game earns (Strategy; only Hexa Fit uses it).
abstract interface class IStarRating<TState> {
  int rate(TState finalState, PlayStats stats);
}
