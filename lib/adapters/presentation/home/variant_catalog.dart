import 'variant_card_view.dart';

/// Port: where the home screen gets the playable variants from.
///
/// Implemented by a fake until the engine exists; later by an adapter over the
/// registered variants (v0 `VariantCatalog` / `IPlayableVariant`).
abstract interface class IVariantCatalog {
  Future<List<VariantCardView>> loadVariants();
}
