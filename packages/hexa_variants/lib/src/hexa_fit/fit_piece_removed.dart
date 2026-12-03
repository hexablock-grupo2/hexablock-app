import 'package:hexa_engine/hexa_engine.dart';

import 'piece_id.dart';

/// [piece] was taken off the figure.
final class FitPieceRemoved extends GameEvent {
  const FitPieceRemoved(this.piece);

  final PieceId piece;

  @override
  String name() => 'fit-piece-removed';
}
