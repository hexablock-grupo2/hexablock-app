/// Something whose randomness comes from a known seed, so the same game can
/// be played again.
abstract interface class IRandomSeeded {
  int seed();
}
