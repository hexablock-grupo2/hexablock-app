import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Gives every game that passes through it the same listeners (Decorator over
/// [IGameSessionRepository]): the way the sound hears a game without any use
/// case knowing about sound.
///
/// A listener is attached once per game, whether the game is new (`save`) or
/// restored from the device (`findActive`), however many times it is saved.
final class ListeningGameSessionRepository<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IGameSessionRepository<TCell, TMove, TState> {
  ListeningGameSessionRepository(
    this._inner,
    Iterable<IGameEventListener> listeners,
  ) : _listeners = List.unmodifiable(listeners);

  final IGameSessionRepository<TCell, TMove, TState> _inner;
  final List<IGameEventListener> _listeners;
  final Expando<bool> _attached = Expando('attached');

  /// A game that cannot be saved is not kept, so it gets no listeners.
  @override
  @useResult
  Future<Result<void, AppError>> save(
    GameSession<TCell, TMove, TState> session,
  ) async {
    final saved = await _inner.save(session);
    if (saved.isSuccess) {
      _attach(session);
    }
    return saved;
  }

  @override
  @useResult
  Future<Result<Optional<GameSession<TCell, TMove, TState>>, AppError>>
  findActive() async {
    final found = await _inner.findActive();
    if (found case Success(value: Present(value: final session))) {
      _attach(session);
    }
    return found;
  }

  @override
  @useResult
  Future<Result<void, AppError>> delete() => _inner.delete();

  void _attach(GameSession<TCell, TMove, TState> session) {
    if (_attached[session] ?? false) {
      return;
    }
    _attached[session] = true;
    for (final listener in _listeners) {
      session.addListener(listener);
    }
  }
}
