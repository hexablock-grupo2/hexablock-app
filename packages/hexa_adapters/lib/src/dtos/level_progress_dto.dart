import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/json_map.dart';
import '../shared/json_support.dart';

/// What the player achieved in one level, as simple values: one entry of
/// `ProgressDto.levels`.
@immutable
final class LevelProgressDto {
  const LevelProgressDto({
    required this.levelId,
    required this.completed,
    required this.best,
    required this.stars,
  });

  final String levelId;
  final bool completed;

  /// The best points, or empty when none have been recorded yet.
  final Optional<int> best;

  final int stars;

  /// The entry written in [json], or empty when it is not one.
  @useResult
  static Optional<LevelProgressDto> read(dynamic json) => switch (json) {
    final JsonMap entry when isMissingOr<int>(entry, 'best') => switch (entry) {
      {
        'levelId': final String levelId,
        'completed': final bool completed,
        'stars': final int stars,
      } =>
        Optional.of(
          LevelProgressDto(
            levelId: levelId,
            completed: completed,
            best: readOptionalField(entry, 'best'),
            stars: stars,
          ),
        ),
      _ => const Optional.empty(),
    },
    _ => const Optional.empty(),
  };

  JsonMap toJson() => {
    'levelId': levelId,
    'completed': completed,
    if (best case Present(value: final points)) 'best': points,
    'stars': stars,
  };

  LevelProgress toLevelProgress() => LevelProgress(
    completed: completed,
    best: switch (best) {
      Present(value: final points) => Optional.of(Score(points)),
      Empty() => const Optional.empty(),
    },
    stars: stars,
  );
}
