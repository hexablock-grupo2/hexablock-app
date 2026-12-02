import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../capabilities/random_source.dart';
import '../contracts/piece_source.dart';

/// Pieces drawn at random from a list of candidates, forever (Hexa Lines'
/// tray, Hexa Merge's new tiles).
///
/// A candidate listed several times comes out more often: for Hexa Merge,
/// nine 2s and one 4 give a 4 one time in ten.
final class RandomPieceSource<TPiece extends Object>
    implements IPieceSource<TPiece> {
  /// Throws [ArgumentError] when [candidates] is empty: there would be
  /// nothing to draw.
  RandomPieceSource(List<TPiece> candidates, this._random)
    : _candidates = List.unmodifiable(candidates) {
    if (_candidates.isEmpty) {
      throw ArgumentError.value(candidates, 'candidates', 'must not be empty');
    }
  }

  final List<TPiece> _candidates;
  final IRandomSource _random;

  /// A random source never runs out.
  @override
  bool isExhausted() => false;

  @override
  @useResult
  Optional<TPiece> next() =>
      Optional.of(_candidates[_random.nextInt(_candidates.length)]);
}
