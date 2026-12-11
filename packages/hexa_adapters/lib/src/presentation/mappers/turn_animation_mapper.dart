import 'package:hexa_engine/hexa_engine.dart';

import '../views/turn_animation.dart';

/// How one variant shows what a turn did (Strategy). It draws its cells with
/// the variant's `BoardViewMapper`, so they look as on the board.
abstract interface class ITurnAnimationMapper<TState> {
  /// How to show the turn that went from [before] to [after]. It ignores the
  /// [events] it does not know.
  TurnAnimation toAnimation(
    TState before,
    List<GameEvent> events,
    TState after,
  );

  /// Every sound id its animations may play.
  Set<String> sounds();
}

/// For a variant that shows the new board at once.
final class NoTurnAnimations<TState> implements ITurnAnimationMapper<TState> {
  const NoTurnAnimations();

  @override
  TurnAnimation toAnimation(
    TState before,
    List<GameEvent> events,
    TState after,
  ) => TurnAnimation.none;

  @override
  Set<String> sounds() => const {};
}
