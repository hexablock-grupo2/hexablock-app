import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import 'level_source.dart';

/// Joins several sources into one (Composite): the bundled levels and the
/// ones from the server.
///
/// A level that appears in more than one source is taken from the last of
/// them, so the sources go from the least to the most trusted.
final class CompositeLevelSource implements ILevelSource {
  CompositeLevelSource(Iterable<ILevelSource> children)
    : _children = List.unmodifiable(children);

  final List<ILevelSource> _children;

  /// The levels of the sources that answered, without repeating an id. It
  /// fails with the first failure only when a source failed and no levels were
  /// gathered, so an unreachable server does not hide the bundled levels.
  @override
  @useResult
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId) async {
    final byId = <String, LevelDto>{};
    AppError? firstFailure;
    for (final child in _children) {
      switch (await child.levelsOf(gameId)) {
        case Failure(:final error):
          firstFailure ??= error;
        case Success(:final value):
          for (final level in value) {
            byId[level.id] = level;
          }
      }
    }
    if (firstFailure != null && byId.isEmpty) {
      return Failure(firstFailure);
    }
    return Success(byId.values.toList());
  }

  /// Asks every source to refresh, even when one fails, so a source that is
  /// down does not stop the others. It answers the first failure.
  @override
  @useResult
  Future<Result<void, AppError>> refresh(GameId gameId) async {
    Result<void, AppError> answer = const Success(null);
    for (final child in _children) {
      final Result<void, AppError> result = await child.refresh(gameId);
      if (answer is Success && result is Failure) {
        answer = result;
      }
    }
    return answer;
  }
}
