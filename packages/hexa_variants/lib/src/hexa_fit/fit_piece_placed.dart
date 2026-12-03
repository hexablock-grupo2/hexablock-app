import 'package:hexa_engine/hexa_engine.dart';

import 'piece_id.dart';

/// [piece] was placed on the figure.
final class FitPiecePlaced extends GameEvent {
  const FitPiecePlaced(this.piece);

  final PieceId piece;

  @override
  String name() => 'fit-piece-placed';
}
