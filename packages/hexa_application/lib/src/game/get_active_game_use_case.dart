import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/query_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'game_session_repository.dart';
import 'get_active_game.dart';

/// The saved game that can be continued, or empty when there is none.
///
/// Never cache it: it changes with every move.
final class GetActiveGameUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements
        IQueryService<GetActiveGame, Optional<ActiveGameResponse<TState>>> {
  GetActiveGameUseCase(this._sessions, this._clock);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IClock _clock;

  @override
  Future<Result<Optional<ActiveGameResponse<TState>>, AppError>> execute(
    GetActiveGame query,
  ) async => switch (await _sessions.findActive()) {
    Failure(:final error) => Failure(error),
    Success(value: Present(value: final session)) => Success(
      Optional.of(describeActiveGame(session, _clock.now())),
    ),
    Success(value: Empty()) => const Success(Optional.empty()),
  };
}
