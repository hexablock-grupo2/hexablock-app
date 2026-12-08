import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';

/// Output port that keeps the one game of a variant that can be continued
/// (Repository).
///
/// It saves what restoring needs: the snapshot with its `undos`, the played
/// time and `seedToContinue()`, so the next piece after reopening the app is
/// the one the player would have got. Only games in progress are saved: when
/// a game ends, its result goes to the progress and then the saved game is
/// deleted, in that order.
abstract interface class IGameSessionRepository<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
> {
  /// Saves [session] in place of the previous saved game. It fails with
  /// [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> save(
    GameSession<TCell, TMove, TState> session,
  );

  /// The saved game, restored and paused, or empty when there is none: not
  /// having a game to continue is normal, not an error.
  @useResult
  Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>
  findActive();

  /// Deletes the saved game. Deleting when there is none is not an error;
  /// failing to write is [AppError.storageUnavailable].
  @useResult
  Future<Result<void, AppError>> delete();
}
