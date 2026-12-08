import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'get_level_selection.dart';
import 'level_ref.dart';
import 'level_repository.dart';
import 'level_slot.dart';
import 'progress_repository.dart';

/// The levels of a game in play order, each one with whether it is open
/// and what the player won in it.
///
/// It first asks for new levels from the server. That is best effort:
/// without network, the levels already on the device are shown, so the
/// game can be played offline.
final class GetLevelSelectionUseCase
    implements IQueryService<GetLevelSelection, List<LevelSlot>> {
  GetLevelSelectionUseCase(this._levels, this._progress, this._unlockPolicy);

  final ILevelRepository _levels;
  final IProgressRepository _progress;
  final ILevelUnlockPolicy _unlockPolicy;

  @override
  Future<Result<List<LevelSlot>, AppError>> execute(
    GetLevelSelection query,
  ) async {
    // Best effort on purpose: a failed download leaves the saved levels.
    final _ = await _levels.refreshFromRemote(query.gameId);
    switch (await _levels.levelsOf(query.gameId)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final refs):
        switch (await _progress.load(query.gameId)) {
          case Failure(:final error):
            return Failure(error);
          case Success(value: final progress):
            return Success(_slotsOf(refs, progress));
        }
    }
  }

  List<LevelSlot> _slotsOf(List<LevelRef> refs, PlayerProgress progress) {
    final inOrder = [...refs]..sort((a, b) => a.order.compareTo(b.order));
    final ordered = [for (final ref in inOrder) ref.levelId];
    return [
      for (final ref in inOrder)
        switch (progress.levelProgress(ref.levelId)) {
          Present(value: final achieved) => LevelSlot(
            levelId: ref.levelId,
            order: ref.order,
            unlocked: _unlockPolicy.isUnlocked(progress, ref.levelId, ordered),
            completed: achieved.completed,
            stars: achieved.stars,
          ),
          Empty() => LevelSlot(
            levelId: ref.levelId,
            order: ref.order,
            unlocked: _unlockPolicy.isUnlocked(progress, ref.levelId, ordered),
            completed: false,
            stars: 0,
          ),
        },
    ];
  }
}
