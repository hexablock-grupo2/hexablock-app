import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';

/// Gives the one factory of a game without levels (Hexa Lines, Hexa Merge).
///
/// Bounded generics: the same as [IGameFactoryProvider].
final class EndlessGameFactoryProvider<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>
    implements IGameFactoryProvider<TCell, TMove, TState, TPiece> {
  const EndlessGameFactoryProvider(this._factory);

  final GameVariantFactory<TCell, TMove, TState, TPiece> _factory;

  /// The factory, or [AdapterErrors.levelNotFound] when a level is asked for:
  /// this game has none.
  @override
  @useResult
  Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>
  factoryFor(Optional<LevelId> level) async => switch (level) {
    Empty() => Success(_factory),
    Present() => const Failure(AdapterErrors.levelNotFound),
  };
}
