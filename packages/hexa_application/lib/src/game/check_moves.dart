import 'package:meta/meta.dart';

/// Query: which of [moves] the active game would accept now.
@immutable
final class CheckMoves<TMove> {
  const CheckMoves(this.moves);

  /// The variant's moves, already built by the screen.
  final List<TMove> moves;
}
