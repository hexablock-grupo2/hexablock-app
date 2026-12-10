import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import '../shared/adapter_errors.dart';
import 'level_reader.dart';
import 'level_source.dart';

/// Gives the factory of one level of a game with levels: it finds the level
/// in the source, reads it, and builds the game's factory from it.
///
/// It is the same class for every game with levels. What changes is the
/// [ILevelReader] and the [build] function that the composition root gives it.
///
/// Bounded generics: `TCell`, `TPiece` and `TLevel` extend `Object` like the
/// engine's type parameters; `TState` extends `IGameState<TCell>` as the
/// factory it builds requires.
final class LevelGameFactoryProvider<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object,
  TLevel extends Object
>
    implements IGameFactoryProvider<TCell, TMove, TState, TPiece> {
  const LevelGameFactoryProvider({
    required this._gameId,
    required this._source,
    required this._reader,
    required this._build,
  });

  final GameId _gameId;
  final ILevelSource _source;
  final ILevelReader<TLevel> _reader;
  final GameVariantFactory<TCell, TMove, TState, TPiece> Function(TLevel level)
  _build;

  /// The factory of [level]. It fails with [AdapterErrors.levelRequired]
  /// when [level] is empty, with [AdapterErrors.levelNotFound] when the
  /// source has no such level, and with [AdapterErrors.invalidLevel] when its
  /// data is not valid.
  @override
  @useResult
  Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>
  factoryFor(Optional<LevelId> level) async {
    switch (level) {
      case Empty():
        return const Failure(AdapterErrors.levelRequired);
      case Present(value: final id):
        switch (await _source.levelsOf(_gameId)) {
          case Failure(:final error):
            return Failure(error);
          case Success(:final value):
            final LevelDto? dto = value
                .where((candidate) => candidate.id == id.value)
                .firstOrNull;
            if (dto == null) {
              return const Failure(AdapterErrors.levelNotFound);
            }
            return switch (_reader.read(dto)) {
              Failure(:final error) => Failure(
                AdapterErrors.invalidLevel(error.message),
              ),
              Success(value: final read) => Success(_build(read)),
            };
        }
    }
  }
}
