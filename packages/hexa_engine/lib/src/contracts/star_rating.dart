import '../shared/score.dart';

/// How many stars the points of a finished game are worth (Strategy; only
/// Hexa Fit uses it).
abstract interface class IStarRating {
  int rate(Score score);
}
