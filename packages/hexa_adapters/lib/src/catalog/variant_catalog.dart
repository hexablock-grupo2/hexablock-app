import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'playable_variant_contract.dart';

/// The variants the app offers, in the order they were registered.
///
/// The composition root fills it once at start-up; the screens only read it,
/// so a new variant appears on them without any edit.
final class VariantCatalog {
  final List<IPlayableVariant> _variants = [];

  /// Adds [variant]. It throws an [ArgumentError] when its game id is
  /// already registered: that is a wiring bug, not something to recover from.
  void register(IPlayableVariant variant) {
    final gameId = variant.descriptor().gameId;
    if (byId(gameId).isPresent) {
      throw ArgumentError.value(
        gameId.value,
        'variant',
        'A variant with this game id is already registered.',
      );
    }
    _variants.add(variant);
  }

  /// Every variant, in registration order. The list cannot be changed.
  List<IPlayableVariant> all() => List.unmodifiable(_variants);

  /// The variant of [id], or empty when none is registered.
  Optional<IPlayableVariant> byId(GameId id) {
    for (final variant in _variants) {
      if (variant.descriptor().gameId == id) {
        return Optional.of(variant);
      }
    }
    return const Optional.empty();
  }
}
