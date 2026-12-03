import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';
import 'level_ref.dart';

/// Output port that lists the levels of each game (Repository).
abstract interface class ILevelRepository {
  /// The levels of [gameId], in play order. A game without levels has an
  /// empty list.
  @useResult
  Future<Result<List<LevelRef>, AppError>> levelsOf(GameId gameId);

  /// Downloads the levels of [gameId] from the server, so the next
  /// [levelsOf] includes the new ones.
  @useResult
  Future<Result<void, AppError>> refreshFromRemote(GameId gameId);
}
