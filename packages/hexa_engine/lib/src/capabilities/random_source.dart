/// Random numbers, injected so that a fixed seed gives repeatable games and
/// tests (§1.4).
abstract interface class IRandomSource {
  /// A number from 0 to [maxExclusive] - 1.
  int nextInt(int maxExclusive);
}
