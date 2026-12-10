import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/views/board_gesture.dart';

/// In Hexa Lines the only move is dropping a tray piece on the board.
final class LinesGestureMapper
    implements IGestureToMoveMapper<PlacePiece, LinesState> {
  const LinesGestureMapper();

  @override
  Optional<PlacePiece> toMove(BoardGesture gesture, LinesState state) =>
      switch (gesture) {
        PlaceTrayItem(:final trayIndex, :final q, :final r) => Optional.of(
          PlacePiece(trayIndex, HexCoord(q, r)),
        ),
        _ => const Optional.empty(),
      };
}
