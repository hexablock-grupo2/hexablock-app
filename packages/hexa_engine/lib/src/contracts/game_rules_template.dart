import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/game_outcome.dart';
import '../turn/rejection_reason.dart';
import '../turn/resolved_turn.dart';
import '../turn/state_change.dart';
import 'game_rules.dart';
import 'game_state.dart';

/// The order of a turn, written once for every variant (Template Method).
///
/// [playTurn] always runs validate → apply → resolve → evaluate. Each variant
/// extends this class and implements only the steps. The steps are
/// `@protected` (the `#` of the class diagram): Dart has no such visibility,
/// so the analyzer enforces it, and code outside the rules class hierarchy
/// can only call [playTurn], or [check] to ask about a move without playing
/// it.
abstract class GameRulesTemplate<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IGameRules<TCell, TMove, TState> {
  const GameRulesTemplate();

  @override
  Result<ResolvedTurn<TState>, RejectionReason> playTurn(
    TState state,
    TMove move,
    Duration elapsed,
  ) {
    final validation = validate(state, move);
    if (validation case Failure(:final error)) {
      return Failure(error);
    }
    final applied = apply(state, move, elapsed);
    final resolved = resolve(applied.state);
    final outcome = evaluate(resolved.state);
    return Success(
      ResolvedTurn(resolved.state, [
        ...applied.events,
        ...resolved.events,
      ], outcome),
    );
  }

  @override
  Result<void, RejectionReason> check(TState state, TMove move) =>
      validate(state, move);

  /// Step 1: whether [move] is allowed in [state], or why not. It only looks:
  /// it uses no random numbers, because [check] calls it too.
  @protected
  Result<void, RejectionReason> validate(TState state, TMove move);

  /// Step 2: the direct effect of [move] (place a piece, slide the tiles…).
  @protected
  StateChange<TState> apply(TState state, TMove move, Duration elapsed);

  /// Step 3, a hook: the chain reaction after the move (clear lines,
  /// cascade, spawn a tile…). By default nothing happens, which is what
  /// Hexa Fit needs.
  @protected
  StateChange<TState> resolve(TState state) => StateChange(state);

  /// Step 4: the verdict after the turn.
  @protected
  GameOutcome evaluate(TState state);
}
