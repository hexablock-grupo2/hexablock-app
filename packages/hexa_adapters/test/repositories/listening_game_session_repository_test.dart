import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

/// The fake cell: any generic code must work with a cell that is not a real
/// variant's.
final class Pebble {
  const Pebble();
}

final class _PebbleState implements IGameState<Pebble> {
  _PebbleState() : _board = HexBoard<Pebble>.empty(HexagonShape(1));

  final HexBoard<Pebble> _board;

  @override
  HexBoard<Pebble> board() => _board;
}

final class _PebbleEvent extends GameEvent {
  const _PebbleEvent();

  @override
  String name() => 'pebble-dropped';
}

/// Accepts every move and answers one event.
final class _PebbleRules implements IGameRules<Pebble, int, _PebbleState> {
  @override
  _PebbleState initialState() => _PebbleState();

  @override
  Result<ResolvedTurn<_PebbleState>, RejectionReason> playTurn(
    _PebbleState state,
    int move,
    Duration elapsed,
  ) => Success(
    ResolvedTurn(_PebbleState(), const [
      _PebbleEvent(),
    ], GameOutcome.inProgress),
  );

  @override
  Result<void, RejectionReason> check(_PebbleState state, int move) =>
      const Success(null);
}

final class _NoPoints implements IScoringPolicy<_PebbleState> {
  @override
  Score score(
    _PebbleState before,
    _PebbleState after,
    List<GameEvent> events,
    PlayStats stats,
  ) => Score.zero;
}

typedef _Session = GameSession<Pebble, int, _PebbleState>;

/// A fixed seed: the games of these tests are the same on every run.
final class _FixedSeed implements IRandomSeeded {
  @override
  int seed() => 42;
}

final DateTime _start = DateTime.utc(2026, 12, 10);

GameEngine<Pebble, int, _PebbleState> _engine() =>
    GameEngine(_PebbleRules(), _NoPoints());

_Session _newSession() => GameSession.start(
  gameId: const GameId('pebble'),
  levelId: const Optional.empty(),
  engine: _engine(),
  random: _FixedSeed(),
  capabilities: VariantCapabilities(),
  starRating: const Optional.empty(),
  startedAt: _start,
);

_Session _restoredSession() => GameSession.restore(
  gameId: const GameId('pebble'),
  levelId: const Optional.empty(),
  engine: _engine(),
  random: _FixedSeed(),
  capabilities: VariantCapabilities(),
  starRating: const Optional.empty(),
  snapshot: GameSnapshot(
    state: _PebbleState(),
    score: Score.zero,
    outcome: GameOutcome.inProgress,
    moves: 3,
    undos: 0,
  ),
  played: const Duration(seconds: 5),
);

/// Keeps the session it is given, and can start with a saved one, the way the
/// local repository answers after the app is reopened.
final class _InMemorySessions
    implements IGameSessionRepository<Pebble, int, _PebbleState> {
  _InMemorySessions({
    GameSession<Pebble, int, _PebbleState>? saved,
    this.saveFails = false,
    this.findFails = false,
  }) : _session = saved == null ? const Optional.empty() : Optional.of(saved);

  final bool saveFails;
  final bool findFails;
  Optional<_Session> _session;

  @override
  Future<Result<void, AppError>> save(_Session session) async {
    if (saveFails) {
      return const Failure(AppError.storageUnavailable());
    }
    _session = Optional.of(session);
    return const Success(null);
  }

  @override
  Future<Result<Optional<_Session>, AppError>> findActive() async => findFails
      ? const Failure(AppError.storageUnavailable())
      : Success(_session);

  @override
  Future<Result<void, AppError>> delete() async {
    _session = const Optional.empty();
    return const Success(null);
  }
}

final class _RecordingListener implements IGameEventListener {
  final List<String> heard = [];

  @override
  void onEvent(GameEvent event) => heard.add(event.name());
}

void _playMove(_Session session) {
  final turn = session.play(1, _start);
  expect(turn.isSuccess, isTrue);
}

void main() {
  late _RecordingListener listener;

  setUp(() {
    listener = _RecordingListener();
  });

  test('should_attach_listener_when_new_session_is_saved', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(_InMemorySessions(), [
      listener,
    ]);
    final session = _newSession();

    // Act
    final saved = await repository.save(session);
    _playMove(session);

    // Assert
    expect(saved.isSuccess, isTrue);
    expect(listener.heard, ['pebble-dropped']);
  });

  test('should_attach_listener_when_session_is_restored', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(
      _InMemorySessions(saved: _restoredSession()),
      [listener],
    );

    // Act
    final found = await repository.findActive();
    final session = switch (found) {
      Success(value: Present(value: final restored)) => restored,
      _ => fail('expected a restored session'),
    };
    expect(session.resume(_start).isSuccess, isTrue);
    _playMove(session);

    // Assert
    expect(listener.heard, ['pebble-dropped']);
  });

  test('should_attach_listener_once_when_session_saved_twice', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(_InMemorySessions(), [
      listener,
    ]);
    final session = _newSession();

    // Act
    final first = await repository.save(session);
    final second = await repository.save(session);
    _playMove(session);

    // Assert
    expect(first.isSuccess && second.isSuccess, isTrue);
    expect(listener.heard, ['pebble-dropped']);
  });

  test('should_attach_listener_once_when_session_saved_then_found', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(_InMemorySessions(), [
      listener,
    ]);
    final session = _newSession();

    // Act
    final saved = await repository.save(session);
    final found = await repository.findActive();
    _playMove(session);

    // Assert
    expect(saved.isSuccess && found.isSuccess, isTrue);
    expect(listener.heard, ['pebble-dropped']);
  });

  test('should_attach_every_listener_when_session_is_saved', () async {
    // Arrange
    final other = _RecordingListener();
    final repository = ListeningGameSessionRepository(_InMemorySessions(), [
      listener,
      other,
    ]);
    final session = _newSession();

    // Act
    final saved = await repository.save(session);
    _playMove(session);

    // Assert
    expect(saved.isSuccess, isTrue);
    expect(listener.heard, ['pebble-dropped']);
    expect(other.heard, ['pebble-dropped']);
  });

  test(
    'should_attach_listener_to_the_new_session_when_game_is_replaced',
    () async {
      // Arrange
      final repository = ListeningGameSessionRepository(_InMemorySessions(), [
        listener,
      ]);
      final first = _newSession();
      final second = _newSession();
      final savedFirst = await repository.save(first);

      // Act
      final savedSecond = await repository.save(second);
      _playMove(second);

      // Assert
      expect(savedFirst.isSuccess && savedSecond.isSuccess, isTrue);
      expect(listener.heard, ['pebble-dropped']);
    },
  );

  test('should_not_attach_listener_when_save_fails', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(
      _InMemorySessions(saveFails: true),
      [listener],
    );
    final session = _newSession();

    // Act
    final saved = await repository.save(session);
    _playMove(session);

    // Assert
    expect(saved.isSuccess, isFalse);
    expect(listener.heard, isEmpty);
  });

  test('should_pass_failure_through_when_saved_game_cannot_be_read', () async {
    // Arrange
    final repository = ListeningGameSessionRepository(
      _InMemorySessions(saved: _restoredSession(), findFails: true),
      [listener],
    );

    // Act
    final found = await repository.findActive();

    // Assert
    expect(found, isA<Failure<Optional<_Session>, AppError>>());
    expect(switch (found) {
      Failure(:final error) => error,
      Success() => null,
    }, const AppError.storageUnavailable());
    expect(listener.heard, isEmpty);
  });
}
