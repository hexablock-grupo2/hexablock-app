import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// Walks part of a board one element at a time (Iterator pattern).
///
/// The board creates the concrete iterators, because they depend on how it
/// is built; whoever walks the board only knows this interface.
///
/// Bounded generic: `T extends Object`, because [next] answers an
/// `Optional<T>` and an `Optional` never holds null.
abstract interface class IHexIterator<T extends Object> {
  /// Whether [next] has another element to give, without taking it.
  bool hasNext();

  /// Takes the next element, or empty when the walk is over.
  @useResult
  Optional<T> next();
}
