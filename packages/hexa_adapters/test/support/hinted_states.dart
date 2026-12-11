import 'dart:math';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/presentation/game/gesture_check.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'variant_fixtures.dart';

/// A state of a real game, what the game said it would allow there, the hint
/// the variant gives, and a way to ask the game about any move.
typedef HintedState<TMove extends Object, TState> = ({
  TState state,
  AllowedGestures allowed,
  IdleHint hint,
  bool Function(TMove move) accepts,
});

/// Answers whether the session accepts each move, without playing it.
final class _SessionCheck<TMove extends Object>
    implements IQueryService<CheckMoves<TMove>, List<bool>> {
  _SessionCheck(this._accepts);

  final bool Function(TMove move) _accepts;

  @override
  Future<Result<List<bool>, AppError>> execute(CheckMoves<TMove> query) async =>
      Success([for (final move in query.moves) _accepts(move)]);
}

/// Plays [count] states of [fixture] with the moves chosen by a fixed seed,
/// starting a new game when one ends, and gives each state to [visit] with
/// the hint of [module]. The allowed gestures are asked exactly as the game
/// screen asks them.
Future<void> visitHintedStates<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  VariantFixture<TCell, TMove, TState, TPiece> fixture,
  IVariantModule<TCell, TMove, TState, TPiece> module,
  void Function(HintedState<TMove, TState> seen) visit, {
  int count = 200,
}) async {
  final at = DateTime.utc(2026, 12, 10);
  final random = Random(1);
  final board = BoardViewMapper<TCell>(module.cells());
  var visited = 0;
  for (var seed = 1; visited < count; seed++) {
    final session = fixture.newGame(seed, at);
    final check = GestureCheck<TMove, TState>(
      _SessionCheck((move) => session.check(move).isSuccess),
      module.gestures(),
    );
    while (visited < count && !session.result().isPresent) {
      final state = session.current().state;
      final allowed = await check.ask(
        board.map(state.board()),
        module.panel().toPanel(state, const Optional.empty()).tray,
        state,
      );
      visit((
        state: state,
        allowed: allowed,
        hint: module.hints().toHint(state, allowed),
        accepts: (move) => session.check(move).isSuccess,
      ));
      visited++;
      for (final move in [...fixture.candidates(state)]..shuffle(random)) {
        if (session.play(move, at).isSuccess) {
          break;
        }
      }
    }
  }
}
