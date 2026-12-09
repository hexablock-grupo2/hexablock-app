import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/saved_game_dto.dart';
import '../serializers/state_serializer.dart';
import '../shared/json_map.dart';
import '../storage/json_reading.dart';
import '../storage/key_value_store.dart';

/// Keeps the saved game of one variant on the device (Repository).
///
/// While the app runs, the game itself stays in memory, with its undo
/// history. After closing the app it is read from the device: the variant's
/// factory provider builds it again for its level, with the saved snapshot,
/// seed and played time.
final class LocalGameSessionRepository<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>
    implements IGameSessionRepository<TCell, TMove, TState> {
  LocalGameSessionRepository({
    required this._store,
    required this._gameId,
    required this._serializer,
    required this._factories,
    required this._clock,
  });

  final IKeyValueStore _store;
  final GameId _gameId;
  final IStateSerializer<TState> _serializer;
  final IGameFactoryProvider<TCell, TMove, TState, TPiece> _factories;
  final IClock _clock;

  Optional<GameSession<TCell, TMove, TState>> _active = const Optional.empty();

  String get _key => 'saved-game.${_gameId.value}';

  /// When the device cannot write, the game in memory is still the previous
  /// one.
  @override
  @useResult
  Future<Result<void, AppError>> save(
    GameSession<TCell, TMove, TState> session,
  ) async {
    final text = jsonEncode(_describe(session).toJson());
    final saved = await _store.write(_key, text);
    if (saved.isSuccess) {
      _active = Optional.of(session);
    }
    return saved;
  }

  @override
  @useResult
  Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>
  findActive() async {
    if (_active case Present()) {
      return Success(_active);
    }
    switch (await readSavedJson(_store, _key)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Success(Optional.empty());
      case Success(value: Present(value: final json)):
        switch (await _restore(json)) {
          case Failure(:final error):
            return Failure(error);
          case Success(value: final session):
            _active = Optional.of(session);
            return Success(_active);
        }
    }
  }

  @override
  @useResult
  Future<Result<void, AppError>> delete() async {
    final deleted = await _store.delete(_key);
    if (deleted.isSuccess) {
      _active = const Optional.empty();
    }
    return deleted;
  }

  SavedGameDto _describe(GameSession<TCell, TMove, TState> session) {
    final snapshot = session.current();
    return SavedGameDto(
      gameId: _gameId.value,
      levelId: switch (session.levelId()) {
        Present(value: final level) => Optional.of(level.value),
        Empty() => const Optional.empty(),
      },
      seed: session.seedToContinue(),
      score: switch (snapshot.score) {
        Present(value: final score) => Optional.of(score.points),
        Empty() => const Optional.empty(),
      },
      moves: snapshot.moves,
      undos: snapshot.undos,
      playedMillis: switch (session.timed()) {
        Present(value: final timer) =>
          timer.elapsed(_clock.now()).inMilliseconds,
        Empty() => 0,
      },
      state: _serializer.toJson(snapshot.state),
    );
  }

  Future<Result<GameSession<TCell, TMove, TState>, AppError>> _restore(
    JsonMap json,
  ) async {
    switch (SavedGameDto.fromJson(json)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final game):
        switch (_serializer.fromJson(game.state)) {
          case Failure(:final error):
            return Failure(error);
          case Success(value: final state):
            return _rebuild(game, state);
        }
    }
  }

  Future<Result<GameSession<TCell, TMove, TState>, AppError>> _rebuild(
    SavedGameDto game,
    TState state,
  ) async {
    final level = switch (game.levelId) {
      Present(:final value) => Optional.of(LevelId(value)),
      Empty() => const Optional<LevelId>.empty(),
    };
    return switch (await _factories.factoryFor(level)) {
      Failure(:final error) => Failure(error),
      Success(value: final factory) => Success(
        factory.restoreSession(
          game.seed,
          GameSnapshot(
            state: state,
            score: switch (game.score) {
              Present(value: final points) => Optional.of(Score(points)),
              Empty() => const Optional.empty(),
            },
            outcome: GameOutcome.inProgress,
            moves: game.moves,
            undos: game.undos,
          ),
          Duration(milliseconds: game.playedMillis),
        ),
      ),
    };
  }
}
