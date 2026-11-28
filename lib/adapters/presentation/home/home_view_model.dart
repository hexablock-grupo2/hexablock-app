import '../common/app_error.dart';
import '../common/result.dart';
import 'playable_variant.dart';
import 'variant_catalog.dart';

/// Home screen view model with the v0 `HomeViewModel` signatures.
class HomeViewModel {
  HomeViewModel({required this.catalog});

  final VariantCatalog catalog;

  /// The games of the suite, in the order they were registered.
  List<IPlayableVariant> games() => catalog.all();

  /// Runs when the home screen opens. In the v0 it syncs progress and the
  /// leaderboard; there are no sync services yet, so it only succeeds.
  Future<Result<void, AppError>> open() async => const Success(null);
}
