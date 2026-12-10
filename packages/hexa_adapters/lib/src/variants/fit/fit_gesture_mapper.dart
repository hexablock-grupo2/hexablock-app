import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/views/board_gesture.dart';
import 'fit_tray.dart';

/// In Hexa Fit the player drops a tray piece on the figure, taps a placed
/// piece to take it off, or turns a tray piece.
///
/// A tray index means the piece at that place of [fitTray]. A gesture with
/// an index outside the tray is not a move.
final class FitGestureMapper
    implements IGestureToMoveMapper<FitMove, FitState> {
  const FitGestureMapper();

  @override
  Optional<FitMove> toMove(BoardGesture gesture, FitState state) =>
      switch (gesture) {
        PlaceTrayItem(:final trayIndex, :final q, :final r) => _trayPiece(
          state,
          trayIndex,
          (piece) {
            return PlaceFitPiece(piece.id, HexCoord(q, r));
          },
        ),
        RotateTrayItem(:final trayIndex, :final clockwise) => _trayPiece(
          state,
          trayIndex,
          (piece) {
            return RotateFitPiece(
              piece.id,
              clockwise
                  ? RotationDirection.clockwise
                  : RotationDirection.counterclockwise,
            );
          },
        ),
        TapCell(:final q, :final r) => switch (state.board().cellAt(
          HexCoord(q, r),
        )) {
          Present(value: final id) => Optional.of(RemoveFitPiece(id)),
          Empty() => const Optional.empty(),
        },
        Swipe() => const Optional.empty(),
      };

  static Optional<FitMove> _trayPiece(
    FitState state,
    int index,
    FitMove Function(FitPiece piece) move,
  ) {
    final tray = fitTray(state);
    return index >= 0 && index < tray.length
        ? Optional.of(move(tray[index]))
        : const Optional.empty();
  }
}
