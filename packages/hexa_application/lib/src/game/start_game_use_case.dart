import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/command_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'game_factory_provider.dart';
import 'game_session_repository.dart';
import 'start_game.dart';

/// Starts a new game of a variant, of a level or endless, and saves it in
/// place of the previous one.
///
/// The seed comes from the clock, so every game is different and a test
/// with a fixed clock gets a fixed game.
final class StartGameUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>
    implements ICommandService<StartGame, ActiveGameResponse<TState>> {
  StartGameUseCase(this._factories, this._sessions, this._clock);

  final IGameFactoryProvider<TCell, TMove, TState, TPiece> _factories;
  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IClock _clock;

  @override
  Future<Result<ActiveGameResponse<TState>, AppError>> execute(
    StartGame command,
  ) async {
    switch (await _factories.factoryFor(command.level)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final factory):
        final now = _clock.now();
        final session = factory.createSession(now.microsecondsSinceEpoch, now);
        return switch (await _sessions.save(session)) {
          Failure(:final error) => Failure(error),
          Success() => Success(describeActiveGame(session, now)),
        };
    }
  }
}
