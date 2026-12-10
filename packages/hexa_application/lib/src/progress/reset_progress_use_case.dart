import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'progress_repository.dart';
import 'reset_progress.dart';

/// Deletes the progress of one game on this device.
///
/// It is the way out when the saved progress cannot be read: every finished
/// game of that variant fails to record its result until the progress is
/// deleted. It never reads the progress, so it works on unreadable data.
/// Resetting twice changes nothing, so it is safe to repeat.
///
/// It changes this device only: the account is not touched (the next sync of
/// a logged-in player brings its progress back) and the saved game of the
/// variant is kept. Do not run it while a game is being saved or a sync is
/// running: both load the progress and then save it, and would write it back.
final class ResetProgressUseCase
    implements ICommandService<ResetProgress, void> {
  ResetProgressUseCase(this._progress);

  final IProgressRepository _progress;

  @override
  Future<Result<void, AppError>> execute(ResetProgress command) =>
      _progress.delete(command.gameId);
}
