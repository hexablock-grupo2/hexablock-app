import 'dart:math' as math;
import 'dart:ui';

/// The angle of a swipe that goes along [way], as the `Swipe` gesture
/// documents it: in screen coordinates (y points down), 0 is east and it grows
/// clockwise, from 0 up to but not including a full turn. On a pointy-top grid
/// south-east is 60 degrees, west 180 and north-east 300.
double swipeAngleOf(Offset way) {
  final angle = way.direction;
  return angle < 0 ? angle + 2 * math.pi : angle;
}
