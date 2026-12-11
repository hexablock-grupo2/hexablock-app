import 'package:meta/meta.dart';

import 'board_gesture.dart';

/// What the game would say to a gesture. `unknown` means it was not asked,
/// so only playing the gesture tells.
enum GestureAnswer { allowed, refused, unknown }

/// What the game would say to each gesture on the board being shown, so the
/// screen can draw where a piece fits without knowing any rule.
@immutable
final class AllowedGestures {
  /// Without arguments, every answer is unknown.
  const AllowedGestures({this.allowed = const {}, this.refused = const {}});

  final Set<BoardGesture> allowed;
  final Set<BoardGesture> refused;

  /// The answer to [gesture]. A swipe counts as the nearest of the six.
  GestureAnswer answerTo(BoardGesture gesture) {
    final asked = switch (gesture) {
      Swipe(:final angleRadians) when angleRadians.isFinite => Swipe.sixth(
        (angleRadians / Swipe.sixthOfATurn).round() % 6,
      ),
      _ => gesture,
    };
    if (allowed.contains(asked)) {
      return GestureAnswer.allowed;
    }
    return refused.contains(asked)
        ? GestureAnswer.refused
        : GestureAnswer.unknown;
  }
}
