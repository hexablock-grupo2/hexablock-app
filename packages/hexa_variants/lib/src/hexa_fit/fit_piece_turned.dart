import 'package:hexa_engine/hexa_engine.dart';

import 'piece_id.dart';

/// [piece] was turned one step, off the figure.
final class FitPieceTurned extends GameEvent {
  const FitPieceTurned(this.piece);

  final PieceId piece;

  @override
  String name() => 'fit-piece-turned';
}
