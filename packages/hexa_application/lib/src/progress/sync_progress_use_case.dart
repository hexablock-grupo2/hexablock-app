import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'progress_repository.dart';
import 'remote_progress_gateway.dart';
import 'sync_progress.dart';

/// Merges the progress on this device with the one in the player's
/// account, keeping the best of both, and leaves the same result in both
/// places.
///
/// It pulls first and only then reads the device, so a result recorded
/// while the pull was waiting for the network is not overwritten. The device
/// is saved before sending, so a failure while sending never loses what was
/// merged. Merging is safe to repeat: the best of the best changes nothing.
final class SyncProgressUseCase implements ICommandService<SyncProgress, void> {
  SyncProgressUseCase(this._local, this._remote);

  final IProgressRepository _local;
  final IRemoteProgressGateway _remote;

  @override
  Future<Result<void, AppError>> execute(SyncProgress command) async {
    final List<PlayerProgress> remote;
    switch (await _remote.pull()) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        remote = value;
    }
    final List<PlayerProgress> local;
    switch (await _local.loadAll()) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        local = value;
    }
    final merged = _mergeByGame(local, remote);
    for (final progress in merged) {
      if (await _local.save(progress) case Failure(:final error)) {
        return Failure(error);
      }
    }
    return _remote.push(merged);
  }

  /// One progress per game: the best of the device and the account when
  /// both have it, or whichever has it.
  static List<PlayerProgress> _mergeByGame(
    List<PlayerProgress> local,
    List<PlayerProgress> remote,
  ) {
    final byGame = {for (final progress in local) progress.gameId: progress};
    for (final progress in remote) {
      final mine = byGame[progress.gameId];
      byGame[progress.gameId] = mine == null ? progress : mine.merge(progress);
    }
    return byGame.values.toList();
  }
}
