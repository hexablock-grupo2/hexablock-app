import 'dart:math' as math;

import '../../adapters/presentation/game/game_view_model.dart';

/// Screen angle (radians, y pointing down, 0 = right) to the closest of the
/// 6 directions of a pointy-top board, which are 60° apart starting at east.
SwipeDirection swipeDirectionFromAngle(double radians) {
  const clockwise = [
    SwipeDirection.east,
    SwipeDirection.southEast,
    SwipeDirection.southWest,
    SwipeDirection.west,
    SwipeDirection.northWest,
    SwipeDirection.northEast,
  ];
  final sector = (radians / (math.pi / 3)).round() % 6;
  return clockwise[sector];
}
