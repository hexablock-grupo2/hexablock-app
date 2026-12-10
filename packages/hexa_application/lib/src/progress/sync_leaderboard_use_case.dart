import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'leaderboard_gateway.dart';
import 'progress_repository.dart';
import 'sync_leaderboard.dart';

/// Sends the best results on this device to the leaderboards, one game at
/// a time. The gateway chooses what each game sends.
///
/// It stops at the first failure: sending again later is safe, because a
/// leaderboard keeps each player's best.
final class SyncLeaderboardUseCase
    implements ICommandService<SyncLeaderboard, void> {
  SyncLeaderboardUseCase(this._progress, this._leaderboard);

  final IProgressRepository _progress;
  final ILeaderboardGateway _leaderboard;

  @override
  Future<Result<void, AppError>> execute(SyncLeaderboard command) async {
    switch (await _progress.loadAll()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final all):
        for (final progress in all) {
          if (await _leaderboard.submit(progress) case Failure(:final error)) {
            return Failure(error);
          }
        }
        return const Success(null);
    }
  }
}
