import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../shared/json_support.dart';
import 'level_progress_dto.dart';

/// The player's progress in one game as simple values, ready to become JSON
/// (DTO).
///
/// The JSON has the same fields as the backend's, so the one saved on the
/// device and the one sent to the server are read by the same code.
@immutable
final class ProgressDto {
  const ProgressDto({
    required this.gameId,
    required this.bestScore,
    required this.levels,
  });

  /// [progress] as simple values.
  factory ProgressDto.fromPlayerProgress(PlayerProgress progress) =>
      ProgressDto(
        gameId: progress.gameId.value,
        bestScore: _points(progress.bestScore),
        levels: [
          for (final MapEntry(key: level, value: won)
              in progress.levels().entries)
            LevelProgressDto(
              levelId: level.value,
              completed: won.completed,
              best: _points(won.best),
              stars: won.stars,
            ),
        ],
      );

  final String gameId;

  /// The best points, or empty when none have been recorded yet.
  final Optional<int> bestScore;

  /// Only the levels with progress.
  final List<LevelProgressDto> levels;

  /// The progress written in [json]. It fails with
  /// [AdapterErrors.unreadableData] when it is not one.
  @useResult
  static Result<ProgressDto, AppError> fromJson(JsonMap json) {
    if (json
        case {
          'gameId': final String gameId,
          'levels': final List<dynamic> entries,
        }
        when isMissingOr<int>(json, 'bestScore')) {
      if (readEach(entries, LevelProgressDto.read) case Present(
        value: final levels,
      )) {
        return Success(
          ProgressDto(
            gameId: gameId,
            bestScore: readOptionalField(json, 'bestScore'),
            levels: levels,
          ),
        );
      }
    }
    return const Failure(AdapterErrors.unreadableData);
  }

  JsonMap toJson() => {
    'gameId': gameId,
    if (bestScore case Present(value: final points)) 'bestScore': points,
    'levels': [for (final level in levels) level.toJson()],
  };

  PlayerProgress toPlayerProgress() {
    var progress = PlayerProgress.empty(GameId(gameId));
    if (bestScore case Present(value: final points)) {
      progress = progress.withBestScore(Score(points));
    }
    for (final level in levels) {
      progress = progress.withLevel(
        LevelId(level.levelId),
        level.toLevelProgress(),
      );
    }
    return progress;
  }

  static Optional<int> _points(Optional<Score> score) => switch (score) {
    Present(value: final present) => Optional.of(present.points),
    Empty() => const Optional.empty(),
  };
}
