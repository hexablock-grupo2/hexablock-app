import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A clock that tells the time the test sets.
final class FixedClock implements IClock {
  FixedClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  void advance(Duration duration) => current = current.add(duration);
}

/// A saved game kept in memory. A test makes the next calls fail by setting
/// one of the `…Failure` fields, and reads what happened from [journal].
final class InMemoryGameSessionRepository<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IGameSessionRepository<TCell, TMove, TState> {
  InMemoryGameSessionRepository({List<String>? journal})
    : journal = journal ?? [];

  /// What happened, in order, such as `save` or `delete`.
  final List<String> journal;

  Optional<GameSession<TCell, TMove, TState>> active = const Optional.empty();

  /// The saved game. Throws [StateError] when there is none.
  GameSession<TCell, TMove, TState> get session => switch (active) {
    Present(:final value) => value,
    Empty() => throw StateError('There is no saved game.'),
  };

  AppError? saveFailure;
  AppError? findFailure;
  AppError? deleteFailure;

  @override
  Future<Result<void, AppError>> save(
    GameSession<TCell, TMove, TState> session,
  ) async {
    if (saveFailure case final error?) {
      return Failure(error);
    }
    journal.add('save');
    active = Optional.of(session);
    return const Success(null);
  }

  @override
  Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>
  findActive() async {
    if (findFailure case final error?) {
      return Failure(error);
    }
    return Success(active);
  }

  @override
  Future<Result<void, AppError>> delete() async {
    if (deleteFailure case final error?) {
      return Failure(error);
    }
    journal.add('delete');
    active = const Optional.empty();
    return const Success(null);
  }
}

/// Gives the factory it was built with, or [failure] when it is set.
final class StubFactoryProvider<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>
    implements IGameFactoryProvider<TCell, TMove, TState, TPiece> {
  StubFactoryProvider(this.factory);

  final GameVariantFactory<TCell, TMove, TState, TPiece> factory;
  AppError? failure;

  /// The level of the last request.
  Optional<LevelId> lastLevel = const Optional.empty();

  @override
  Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>
  factoryFor(Optional<LevelId> level) async {
    lastLevel = level;
    if (failure case final error?) {
      return Failure(error);
    }
    return Success(factory);
  }
}

/// Progress kept in memory, with failures a test can switch on.
final class InMemoryProgressRepository implements IProgressRepository {
  InMemoryProgressRepository({List<String>? journal}) : journal = journal ?? [];

  final List<String> journal;
  final Map<GameId, PlayerProgress> saved = {};
  AppError? loadFailure;
  AppError? saveFailure;
  AppError? loadAllFailure;
  AppError? deleteFailure;

  @override
  Future<Result<void, AppError>> delete(GameId gameId) async {
    if (deleteFailure case final error?) {
      return Failure(error);
    }
    journal.add('delete');
    saved.remove(gameId);
    return const Success(null);
  }

  @override
  Future<Result<PlayerProgress, AppError>> load(GameId gameId) async {
    if (loadFailure case final error?) {
      return Failure(error);
    }
    return Success(saved[gameId] ?? PlayerProgress.empty(gameId));
  }

  @override
  Future<Result<void, AppError>> save(PlayerProgress progress) async {
    if (saveFailure case final error?) {
      return Failure(error);
    }
    journal.add('record');
    saved[progress.gameId] = progress;
    return const Success(null);
  }

  @override
  Future<Result<List<PlayerProgress>, AppError>> loadAll() async {
    if (loadAllFailure case final error?) {
      return Failure(error);
    }
    return Success(saved.values.toList());
  }
}
