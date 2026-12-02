import '../capabilities/random_seeded.dart';
import '../capabilities/random_source.dart';

/// Random numbers from a known seed, with the project's own generator, so
/// the same seed always gives the same numbers: on the phone, on the web and
/// with any Dart version. A game can then be replayed and tested (§1.4).
///
/// The generator is xorshift32 (George Marsaglia, "Xorshift RNGs", Journal
/// of Statistical Software, 2003): three shifts and three XORs, kept to
/// 32 bits. Only bit operations are used, because on the web numbers are
/// JavaScript numbers and only bit operations give exactly the same 32-bit
/// results as on the phone.
final class SeededRandomSource implements IRandomSource, IRandomSeeded {
  /// Only the lowest 32 bits of [seed] are used. A seed of 0 would give only
  /// zeros, so it is replaced by a fixed value that is not 0.
  SeededRandomSource(int seed) : _state = _usable(seed);

  static const int _mask = 0xFFFFFFFF;
  static const int _replacementForZero = 0x9E3779B9;

  /// How many different values one step gives: from 1 to 2^32 - 1.
  static const int _values = 0xFFFFFFFF;

  /// The whole state of the generator: one 32-bit number, never 0.
  int _state;

  /// A number from 0 to [maxExclusive] - 1, every one equally likely.
  ///
  /// Throws [ArgumentError] when [maxExclusive] is below 1 or above 2^32 - 1:
  /// there is no number to choose, or more than the generator can give.
  @override
  int nextInt(int maxExclusive) {
    if (maxExclusive < 1 || maxExclusive > _values) {
      throw ArgumentError.value(
        maxExclusive,
        'maxExclusive',
        'must be between 1 and 2^32 - 1',
      );
    }
    // The top values that do not fill a whole round of [maxExclusive] are
    // skipped, so no result comes up more often than another.
    final limit = _values - _values % maxExclusive;
    var value = _step() - 1;
    while (value >= limit) {
      value = _step() - 1;
    }
    return value % maxExclusive;
  }

  /// The current state. The whole state is this one number, so a new
  /// generator built with it continues exactly where this one is.
  @override
  int seed() => _state;

  /// One step of xorshift32. The result is never 0.
  int _step() {
    var x = _state;
    x ^= (x << 13) & _mask;
    x ^= x >> 17;
    x ^= (x << 5) & _mask;
    _state = x;
    return x;
  }

  static int _usable(int seed) {
    final low = seed & _mask;
    return low == 0 ? _replacementForZero : low;
  }
}
