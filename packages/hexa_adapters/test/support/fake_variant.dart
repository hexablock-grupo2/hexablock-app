import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A variant that is only a descriptor and a saved game answer, for the
/// screens that list variants but never play them.
final class FakeVariant implements IPlayableVariant {
  FakeVariant(
    String id, {
    this.saved = const Success(false),
    this.hasLevels = false,
    this.unit = LeaderboardUnit.points,
    this.maxStars = const Optional.empty(),
  }) : gameId = GameId(id);

  final GameId gameId;
  final Result<bool, AppError> saved;
  final bool hasLevels;
  final LeaderboardUnit unit;
  final Optional<int> maxStars;

  @override
  VariantDescriptor descriptor() => VariantDescriptor(
    gameId: gameId,
    hasLevels: hasLevels,
    hasUndo: false,
    hasRedo: false,
    timed: false,
    leaderboardUnit: unit,
    maxStars: maxStars,
  );

  @override
  Future<Result<bool, AppError>> hasSavedGame() async => saved;

  @override
  IGameViewModel createGameViewModel() =>
      throw UnsupportedError('A fake variant is not played.');
}

/// A catalog with [variants] registered in order.
VariantCatalog catalogOf(List<IPlayableVariant> variants) {
  final catalog = VariantCatalog();
  variants.forEach(catalog.register);
  return catalog;
}

/// A game view model that only records the levels it is asked to start.
final class RecordingGame extends ObservableViewModel
    implements IGameViewModel {
  /// Every level asked, in order.
  final List<Optional<LevelId>> started = [];

  @override
  GameScreenState get state => throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> start(
    Optional<LevelId> level,
  ) async {
    started.add(level);
    return Success(
      GameScreenState.initial(
        const VariantDescriptor(
          gameId: GameId('recording'),
          hasLevels: false,
          hasUndo: false,
          hasRedo: false,
          timed: false,
          leaderboardUnit: LeaderboardUnit.points,
          maxStars: Optional.empty(),
        ),
        DateTime.utc(2026, 12, 10),
      ),
    );
  }

  @override
  Future<Result<GameScreenState, AppError>> continueGame() =>
      throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture) =>
      throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> undo() =>
      throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> redo() =>
      throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> pause() =>
      throw UnsupportedError('Not used.');

  @override
  Future<Result<GameScreenState, AppError>> resume() =>
      throw UnsupportedError('Not used.');

  @override
  void selectTrayItem(Optional<int> index) =>
      throw UnsupportedError('Not used.');

  @override
  IdleHint idleHint() => throw UnsupportedError('Not used.');
}
