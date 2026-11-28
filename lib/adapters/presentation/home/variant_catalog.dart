import 'playable_variant.dart';

/// The games registered in the composition root (v0 `VariantCatalog`). A new
/// variant is one more [register] call; no screen changes.
class VariantCatalog {
  final List<IPlayableVariant> _variants = [];

  /// Adds [variant]; its game id must be unique.
  void register(IPlayableVariant variant) {
    if (byId(variant.gameId()) != null) {
      throw ArgumentError.value(
        variant.gameId(),
        'variant',
        'Game id already registered',
      );
    }
    _variants.add(variant);
  }

  /// Every registered game, in registration order.
  List<IPlayableVariant> all() => List.unmodifiable(_variants);

  /// The game with [gameId], or null when it is not registered.
  IPlayableVariant? byId(String gameId) {
    for (final variant in _variants) {
      if (variant.gameId() == gameId) return variant;
    }
    return null;
  }
}
