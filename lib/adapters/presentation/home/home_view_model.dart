import '../observable_view_model.dart';
import 'variant_catalog.dart';
import 'variant_card_view.dart';

/// What the home screen shows. Holds data only, never translated text.
sealed class HomeState {
  const HomeState();
}

final class HomeLoading extends HomeState {
  const HomeLoading();
}

final class HomeLoaded extends HomeState {
  const HomeLoaded(this.variants);

  final List<VariantCardView> variants;
}

final class HomeFailed extends HomeState {
  const HomeFailed();
}

/// Home screen view model: loads the variant list and exposes it as [state].
class HomeViewModel extends ObservableViewModel {
  HomeViewModel(this._catalog);

  final IVariantCatalog _catalog;
  HomeState _state = const HomeLoading();

  HomeState get state => _state;

  /// Loads (or reloads, after a failure) the variants.
  Future<void> load() async {
    _setState(const HomeLoading());
    try {
      final variants = await _catalog.loadVariants();
      _setState(HomeLoaded(List.unmodifiable(variants)));
    } on Exception {
      _setState(const HomeFailed());
    }
  }

  void _setState(HomeState next) {
    _state = next;
    notify();
  }
}
