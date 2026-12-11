import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'active_game_support.dart';
import 'check_moves.dart';
import 'game_session_repository.dart';

/// Whether the active game would accept each move, in the order asked,
/// without playing any of them.
final class CheckMovesUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IQueryService<CheckMoves<TMove>, List<bool>> {
  CheckMovesUseCase(this._sessions);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;

  @override
  Future<Result<List<bool>, AppError>> execute(CheckMoves<TMove> query) async =>
      switch (await requireActiveGame(_sessions)) {
        Failure(:final error) => Failure(error),
        Success(value: final session) => Success([
          for (final move in query.moves) session.check(move).isSuccess,
        ]),
      };
}
