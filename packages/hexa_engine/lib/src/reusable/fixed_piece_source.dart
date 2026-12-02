import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../contracts/piece_source.dart';

/// The pieces of a level, in order and once each (Hexa Fit).
///
/// Mutable: every [next] takes one piece. A new game gets a new source from
/// its factory.
final class FixedPieceSource<TPiece extends Object>
    implements IPieceSource<TPiece> {
  FixedPieceSource(List<TPiece> pieces) : _pieces = List.unmodifiable(pieces);

  final List<TPiece> _pieces;
  var _nextIndex = 0;

  @override
  bool isExhausted() => _nextIndex >= _pieces.length;

  @override
  @useResult
  Optional<TPiece> next() => isExhausted()
      ? const Optional.empty()
      : Optional.of(_pieces[_nextIndex++]);
}
