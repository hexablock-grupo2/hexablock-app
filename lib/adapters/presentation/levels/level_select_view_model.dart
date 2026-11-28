import '../common/app_error.dart';
import '../common/result.dart';

/// One level as the level selection shows it (v0 `LevelSlot` fields, with a
/// `String` level id until the engine's `LevelId` exists).
final class LevelSlotView {
  const LevelSlotView({
    required this.levelId,
    required this.order,
    required this.unlocked,
    this.completed = false,
    this.stars = 0,
  });

  final String levelId;

  /// 1-based position in the progression.
  final int order;
  final bool unlocked;
  final bool completed;

  /// Best result, 0 to [maxStars].
  final int stars;

  static const int maxStars = 3;
}

/// Totals shown above the level grid.
extension LevelProgressSummary on List<LevelSlotView> {
  int get completedCount => where((slot) => slot.completed).length;
  int get starCount => fold(0, (sum, slot) => sum + slot.stars);
  int get maxStarCount => length * LevelSlotView.maxStars;
}

/// Port: the levels of a level-based variant with the player's progress.
/// Later backed by the level repository and the progress model (v0
/// `GetLevelSelection` query).
abstract interface class ILevelCatalog {
  Future<List<LevelSlotView>> levelsOf(String variantId);
}

/// Error codes of [LevelSelectViewModel] failures.
abstract final class LevelErrorCodes {
  static const String levelsUnavailable = 'levels-unavailable';
}

/// Level selection view model with the v0 `LevelSelectViewModel` signature.
class LevelSelectViewModel {
  LevelSelectViewModel({required this.catalog});

  final ILevelCatalog catalog;

  /// The levels of [gameId] in progression order.
  Future<Result<List<LevelSlotView>, AppError>> slots(String gameId) async {
    try {
      return Success(List.unmodifiable(await catalog.levelsOf(gameId)));
    } on Exception catch (error) {
      return Failure(
        AppError(LevelErrorCodes.levelsUnavailable, error.toString()),
      );
    }
  }
}
