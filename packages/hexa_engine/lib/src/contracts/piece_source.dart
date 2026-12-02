import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// Where the pieces come from (Strategy): random with a seed, or a fixed
/// list from a level.
///
/// Bounded generic: `TPiece extends Object`, because [next] answers an
/// `Optional<TPiece>` and an `Optional` never holds null.
abstract interface class IPieceSource<TPiece extends Object> {
  /// Whether the source has no more pieces, without taking one. A random
  /// source never runs out.
  bool isExhausted();

  /// Takes the next piece, or empty when the source has run out.
  @useResult
  Optional<TPiece> next();
}
