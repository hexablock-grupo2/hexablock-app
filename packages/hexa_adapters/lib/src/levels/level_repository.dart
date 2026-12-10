import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'level_source.dart';

/// The list of levels that layer 2 sees, taken from a [ILevelSource]
/// (Repository).
///
/// It keeps only the id and the order of each level: the level's data is read
/// when the game starts.
final class LevelRepository implements ILevelRepository {
  LevelRepository(this._source);

  final ILevelSource _source;

  @override
  @useResult
  Future<Result<List<LevelRef>, AppError>> levelsOf(GameId gameId) async =>
      switch (await _source.levelsOf(gameId)) {
        Failure(:final error) => Failure(error),
        Success(:final value) => Success(
          [
            for (final level in value)
              LevelRef(levelId: LevelId(level.id), order: level.order),
          ]..sort(_inPlayOrder),
        ),
      };

  @override
  @useResult
  Future<Result<void, AppError>> refreshFromRemote(GameId gameId) =>
      _source.refresh(gameId);

  static int _inPlayOrder(LevelRef a, LevelRef b) => a.order != b.order
      ? a.order.compareTo(b.order)
      : a.levelId.value.compareTo(b.levelId.value);
}
