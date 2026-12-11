import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/views/allowed_gestures.dart';
import '../../presentation/views/board_gesture.dart';
import '../../presentation/views/idle_hint.dart';

/// Hints every swipe the game allows, that is, those that move something.
final class MergeIdleHint implements IIdleHintMapper<MergeState> {
  const MergeIdleHint();

  static const int _directions = 6;

  @override
  IdleHint toHint(MergeState state, AllowedGestures allowed) => IdleHint(
    swipes: [
      for (var n = 0; n < _directions; n++)
        if (allowed.answerTo(Swipe.sixth(n)) == GestureAnswer.allowed) n,
    ],
  );
}
