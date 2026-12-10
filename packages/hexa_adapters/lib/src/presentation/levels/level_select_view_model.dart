import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../../catalog/variant_catalog.dart';
import '../observable_view_model.dart';
import 'level_slot_view.dart';

/// What the level selection screen draws.
@immutable
final class LevelSelectState {
  const LevelSelectState({
    required this.slots,
    required this.completed,
    required this.stars,
    required this.maxStars,
  });

  /// No levels loaded yet.
  static const LevelSelectState empty = LevelSelectState(
    slots: [],
    completed: 0,
    stars: 0,
    maxStars: Optional.empty(),
  );

  /// The levels in play order. The list is not copied: whoever builds the
  /// state must not change it afterwards.
  final List<LevelSlotView> slots;

  /// How many levels the player has won.
  final int completed;

  /// The stars won in all the levels together.
  final int stars;

  /// The most stars one level gives, or empty when the variant has none.
  final Optional<int> maxStars;
}

/// Loads the levels of a game for the level selection screen.
final class LevelSelectViewModel extends ObservableViewModel {
  LevelSelectViewModel({required this._levels, required this._catalog});

  final IQueryService<GetLevelSelection, List<LevelSlot>> _levels;
  final VariantCatalog _catalog;

  LevelSelectState _state = LevelSelectState.empty;

  LevelSelectState get state => _state;

  /// How many loads were started. An answer that arrives after a newer load
  /// started is stale and does not touch the state.
  int _requests = 0;

  /// Loads the levels of [gameId]. On a failure the state does not change.
  /// When a newer call started meanwhile, the answer is returned but the
  /// state keeps the result of the newer call.
  Future<Result<List<LevelSlotView>, AppError>> slots(GameId gameId) async {
    final request = ++_requests;
    switch (await _levels.execute(GetLevelSelection(gameId))) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final loaded):
        final views = List<LevelSlotView>.unmodifiable(
          loaded.map(LevelSlotView.of),
        );
        if (request != _requests) {
          return Success(views);
        }
        _state = LevelSelectState(
          slots: views,
          completed: views.where((slot) => slot.completed).length,
          stars: views.fold(0, (total, slot) => total + slot.stars),
          maxStars: switch (_catalog.byId(gameId)) {
            Present(value: final variant) => variant.descriptor().maxStars,
            Empty() => const Optional.empty(),
          },
        );
        notifyListeners();
        return Success(views);
    }
  }
}
