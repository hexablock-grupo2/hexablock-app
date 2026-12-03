import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';

/// Output port that gives the factory of a variant's game (Abstract Factory
/// provider).
///
/// The use cases never name a variant: each variant gets its own provider in
/// the composition root, and the use cases only see the generic factory.
abstract interface class IGameFactoryProvider<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
> {
  /// The factory for [level], or for the endless game when [level] is
  /// empty. It fails when the level does not exist or cannot be read.
  @useResult
  Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>
  factoryFor(Optional<LevelId> level);
}
