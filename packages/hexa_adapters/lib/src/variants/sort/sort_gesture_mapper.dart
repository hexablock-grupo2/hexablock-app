import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/views/board_gesture.dart';

/// In Hexa Sort the only move is putting the offered stack on a cell. The
/// tray holds that one stack, so a tap on a cell means the same as dropping
/// it there.
final class SortGestureMapper
    implements IGestureToMoveMapper<PlaceStack, SortState> {
  const SortGestureMapper();

  @override
  Optional<PlaceStack> toMove(BoardGesture gesture, SortState state) =>
      switch (gesture) {
        TapCell(:final q, :final r) => Optional.of(PlaceStack(HexCoord(q, r))),
        PlaceTrayItem(trayIndex: 0, :final q, :final r) => Optional.of(
          PlaceStack(HexCoord(q, r)),
        ),
        _ => const Optional.empty(),
      };
}
