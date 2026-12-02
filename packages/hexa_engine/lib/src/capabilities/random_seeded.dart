/// Something whose randomness comes from a known seed, so a game can be
/// replayed or continued with the same random numbers.
abstract interface class IRandomSeeded {
  /// The seed to continue from here: a new generator built with it gives the
  /// numbers this one would give next. Before any number is taken, it is the
  /// starting seed.
  int seed();
}
