/// Walks part of a board one element at a time (Iterator pattern).
///
/// The board creates the concrete iterators, because they depend on how it
/// is built; whoever walks the board only knows this interface.
abstract interface class IHexIterator<T> {
  /// Whether [next] has another element to give.
  bool hasNext();

  /// The next element. Call it only after [hasNext] returned `true`;
  /// otherwise it throws [StateError].
  T next();
}
