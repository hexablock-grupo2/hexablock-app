import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// An [ILevelSource] with fixed levels. It fails with [error] when one is
/// given, and counts how many times it was asked to refresh.
final class StubLevelSource implements ILevelSource {
  StubLevelSource(this.levels, {this.error});

  final List<LevelDto> levels;
  final AppError? error;
  int refreshes = 0;

  @override
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId) async {
    final failure = error;
    if (failure != null) {
      return Failure(failure);
    }
    return Success([
      for (final level in levels)
        if (level.gameId == gameId.value) level,
    ]);
  }

  @override
  Future<Result<void, AppError>> refresh(GameId gameId) async {
    refreshes++;
    final failure = error;
    return failure == null ? const Success(null) : Failure(failure);
  }
}
