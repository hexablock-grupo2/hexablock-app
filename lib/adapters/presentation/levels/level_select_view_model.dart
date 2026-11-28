import '../observable_view_model.dart';

/// One level as the level selection shows it.
final class LevelSlotView {
  const LevelSlotView({
    required this.levelId,
    required this.number,
    required this.unlocked,
    this.completed = false,
    this.stars = 0,
  });

  final String levelId;

  /// 1-based position in the progression.
  final int number;
  final bool unlocked;
  final bool completed;

  /// Best result, 0 to [maxStars].
  final int stars;

  static const int maxStars = 3;
}

/// Port: the levels of a level-based variant with the player's progress.
/// Later backed by the level repository and the progress model (v0
/// `GetLevelSelection` query).
abstract interface class ILevelCatalog {
  Future<List<LevelSlotView>> levelsOf(String variantId);
}

sealed class LevelSelectState {
  const LevelSelectState();
}

final class LevelSelectLoading extends LevelSelectState {
  const LevelSelectLoading();
}

final class LevelSelectLoaded extends LevelSelectState {
  const LevelSelectLoaded(this.slots);

  final List<LevelSlotView> slots;

  int get completedCount => slots.where((slot) => slot.completed).length;
  int get starCount => slots.fold(0, (sum, slot) => sum + slot.stars);
  int get maxStarCount => slots.length * LevelSlotView.maxStars;
}

final class LevelSelectFailed extends LevelSelectState {
  const LevelSelectFailed();
}

/// Level selection view model for one variant (Hexa Fit, Hexa Sort).
class LevelSelectViewModel extends ObservableViewModel {
  LevelSelectViewModel({required this.variantId, required this.catalog});

  final String variantId;
  final ILevelCatalog catalog;
  LevelSelectState _state = const LevelSelectLoading();

  LevelSelectState get state => _state;

  Future<void> load() async {
    _setState(const LevelSelectLoading());
    try {
      final slots = await catalog.levelsOf(variantId);
      _setState(LevelSelectLoaded(List.unmodifiable(slots)));
    } on Exception {
      _setState(const LevelSelectFailed());
    }
  }

  void _setState(LevelSelectState next) {
    _state = next;
    notify();
  }
}
