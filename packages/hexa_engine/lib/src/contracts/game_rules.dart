import 'package:hexa_common/hexa_common.dart';

import '../turn/rejection_reason.dart';
import '../turn/resolved_turn.dart';
import 'game_state.dart';

/// The rules of a variant: the contract the engine depends on.
///
/// Bounded generic: `TState extends IGameState<TCell>`, so the engine can ask
/// any state for its board without knowing which variant it is.
abstract interface class IGameRules<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
> {
  /// The state a new game starts from.
  TState initialState();

  /// Plays a whole turn. Answers the resolved turn, or why [move] was
  /// rejected. [elapsed] is the time already played, for rules that use it.
  Result<ResolvedTurn<TState>, RejectionReason> playTurn(
    TState state,
    TMove move,
    Duration elapsed,
  );

  /// Whether [move] is allowed in [state], or why not. It answers without
  /// playing: no events and no random numbers.
  Result<void, RejectionReason> check(TState state, TMove move);
}
