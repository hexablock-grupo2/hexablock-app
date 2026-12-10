import 'package:hexa_common/hexa_common.dart';

import '../views/board_gesture.dart';

/// How one variant turns a gesture into a move (Strategy).
abstract interface class IGestureToMoveMapper<TMove extends Object, TState> {
  /// The move that [gesture] means in [state], or empty when it is not a
  /// move of this variant.
  Optional<TMove> toMove(BoardGesture gesture, TState state);
}
