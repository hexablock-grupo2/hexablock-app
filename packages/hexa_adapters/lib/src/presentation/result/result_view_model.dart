import 'dart:async';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../game/game_view_model_contract.dart';
import '../observable_view_model.dart';
import '../presentation_errors.dart';
import '../views/game_screen_state.dart';

/// How a finished game ended, as the result screen draws it.
@immutable
final class ResultView {
  const ResultView({
    required this.gameId,
    required this.levelId,
    required this.victory,
    required this.score,
    required this.stars,
    required this.hasNextLevel,
  });

  /// The result of [result]. [hasNextLevel] starts false until the view
  /// model finds out.
  factory ResultView.of(GameResult result, {bool hasNextLevel = false}) =>
      ResultView(
        gameId: result.gameId,
        levelId: result.levelId,
        victory: result.outcome == GameOutcome.victory,
        score: result.score.points,
        stars: result.stars,
        hasNextLevel: hasNextLevel,
      );

  final GameId gameId;

  /// The level played, or empty for the endless variants.
  final Optional<LevelId> levelId;

  final bool victory;
  final int score;

  /// The stars won, or empty when the variant gives none.
  final Optional<int> stars;

  /// Whether the player can go on to a next level that is open.
  final bool hasNextLevel;

  /// This result, with [hasNextLevel] changed.
  ResultView withNextLevel(bool hasNextLevel) => ResultView(
    gameId: gameId,
    levelId: levelId,
    victory: victory,
    score: score,
    stars: stars,
    hasNextLevel: hasNextLevel,
  );

  @override
  bool operator ==(Object other) =>
      other is ResultView &&
      other.gameId == gameId &&
      other.levelId == levelId &&
      other.victory == victory &&
      other.score == score &&
      other.stars == stars &&
      other.hasNextLevel == hasNextLevel;

  @override
  int get hashCode =>
      Object.hash(gameId, levelId, victory, score, stars, hasNextLevel);
}

/// The result screen: what to do after a game ends.
///
/// Starting again goes through the same [IGameViewModel] that played the
/// game, so the game screen shows the new game.
final class ResultViewModel extends ObservableViewModel {
  ResultViewModel({
    required this._game,
    required GameResult result,
    required this._levels,
    this._publish = const Optional.empty(),
  }) : _state = ResultView.of(result);

  final IGameViewModel _game;
  final IQueryService<GetLevelSelection, List<LevelSlot>> _levels;
  final Optional<ICommandService<SyncLeaderboard, void>> _publish;

  ResultView _state;

  ResultView get state => _state;

  /// Finds out whether there is a next level, then sends the result to the
  /// leaderboards when a publisher was given.
  ///
  /// Sending is best effort: nobody waits for it, and a failure never reaches
  /// the player. When the levels cannot be read, the failure is answered and
  /// there is no next level.
  Future<Result<ResultView, AppError>> open() async {
    final next = await _findNextLevel();
    _state = _state.withNextLevel(switch (next) {
      Success(value: Present()) => true,
      _ => false,
    });
    notifyListeners();
    if (_publish case Present(value: final publish)) {
      unawaited(publish.execute(const SyncLeaderboard()));
    }
    return switch (next) {
      Failure(:final error) => Failure(error),
      Success() => Success(_state),
    };
  }

  /// Starts the next open level. It fails with `no-next-level` when there is
  /// none.
  Future<Result<GameScreenState, AppError>> nextLevel() async {
    switch (await _findNextLevel()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Failure(PresentationErrors.noNextLevel);
      case Success(value: Present(value: final level)):
        return _game.start(Optional.of(level));
    }
  }

  /// Plays the same level again, or a new endless game.
  Future<Result<GameScreenState, AppError>> retry() =>
      _game.start(_state.levelId);

  /// The open level that follows the one just played.
  Future<Result<Optional<LevelId>, AppError>> _findNextLevel() async {
    final Optional<LevelId> played = _state.levelId;
    if (played case Present(value: final playedId)) {
      switch (await _levels.execute(GetLevelSelection(_state.gameId))) {
        case Failure(:final error):
          return Failure(error);
        case Success(value: final slots):
          final inOrder = [...slots]
            ..sort((a, b) => a.order.compareTo(b.order));
          final index = inOrder.indexWhere((slot) => slot.levelId == playedId);
          if (index >= 0 && index + 1 < inOrder.length) {
            final next = inOrder[index + 1];
            if (next.unlocked) {
              return Success(Optional.of(next.levelId));
            }
          }
      }
    }
    return const Success(Optional.empty());
  }
}
