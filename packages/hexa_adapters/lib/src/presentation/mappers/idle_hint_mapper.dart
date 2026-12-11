import '../views/allowed_gestures.dart';
import '../views/idle_hint.dart';

/// How one variant helps a player who is stuck (Strategy). It chooses among
/// the gestures that the game said it would allow, so it does not decide which
/// moves are legal.
abstract interface class IIdleHintMapper<TState> {
  /// What to show for [state], given what the game would say to each gesture
  /// on it. [IdleHint.none] when there is nothing to suggest.
  IdleHint toHint(TState state, AllowedGestures allowed);
}

/// For a variant without a hint.
final class NoIdleHint<TState> implements IIdleHintMapper<TState> {
  const NoIdleHint();

  @override
  IdleHint toHint(TState state, AllowedGestures allowed) => IdleHint.none;
}
