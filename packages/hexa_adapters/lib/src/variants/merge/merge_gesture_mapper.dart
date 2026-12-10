import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/views/board_gesture.dart';

/// In Hexa Merge the only move is a slide, and a swipe means the slide in
/// the direction nearest to it.
final class MergeGestureMapper
    implements IGestureToMoveMapper<Slide, MergeState> {
  const MergeGestureMapper();

  /// 60 degrees in radians. The directions are listed clockwise from east,
  /// one every 60 degrees, which is the order of the swipe angle on a
  /// pointy-top grid. (The layer keeps to `dart:core`, so no `pi` here.)
  static const double _step = 1.0471975511965976;

  @override
  Optional<Slide> toMove(BoardGesture gesture, MergeState state) =>
      switch (gesture) {
        Swipe(:final angleRadians) when angleRadians.isFinite => Optional.of(
          Slide(
            HexDirection.values[(angleRadians / _step).round() %
                HexDirection.values.length],
          ),
        ),
        _ => const Optional.empty(),
      };
}
