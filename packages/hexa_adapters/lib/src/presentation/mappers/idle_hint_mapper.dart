import '../views/allowed_gestures.dart';
import '../views/idle_hint.dart';

/// How one variant helps a player who is stuck (Strategy). It reads what the
/// game would allow, so it never repeats a rule.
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
