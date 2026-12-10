import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';

/// Where the levels of a game come from: the files bundled with the app, the
/// server, or both.
abstract interface class ILevelSource {
  /// Every level of [gameId] that this source has.
  @useResult
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId);

  /// Asks for the latest levels of [gameId]. A source that cannot change
  /// does nothing.
  @useResult
  Future<Result<void, AppError>> refresh(GameId gameId);
}
