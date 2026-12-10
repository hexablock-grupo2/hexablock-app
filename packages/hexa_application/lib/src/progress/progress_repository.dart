import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';

/// Output port that keeps the player's progress on this device, one
/// [PlayerProgress] per game (Repository).
abstract interface class IProgressRepository {
  /// The progress in [gameId]. A game never played has empty progress, not
  /// an error.
  @useResult
  Future<Result<PlayerProgress, AppError>> load(GameId gameId);

  /// Saves [progress] in place of the previous progress of its game. It
  /// fails with [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> save(PlayerProgress progress);

  /// Deletes the progress of [gameId] only, so the game starts from zero
  /// again. It works also when the saved progress cannot be read, and when
  /// there is none. It changes this device only, not the player's account,
  /// and it leaves the saved game alone. It fails with
  /// [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> delete(GameId gameId);

  /// The progress in every game played on this device.
  @useResult
  Future<Result<List<PlayerProgress>, AppError>> loadAll();
}
