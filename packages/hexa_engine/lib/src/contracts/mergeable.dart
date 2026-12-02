/// A cell that can merge with another cell of its own type (Hexa Merge).
///
/// Bounded generic: `T extends IMergeable<T>`, so merging two cells of a
/// type gives a cell of that same type (two `NumberTile`s give a
/// `NumberTile`).
abstract interface class IMergeable<T extends IMergeable<T>> {
  /// Whether this cell and [other] merge when they collide.
  bool canMergeWith(T other);

  /// The cell that results from merging this cell with [other].
  T mergeWith(T other);
}
