import '../common/app_error.dart';
import '../common/result.dart';
import '../levels/level_select_view_model.dart';

/// One row of the leaderboard (v0 `LeaderboardEntry` fields).
final class LeaderboardEntryView {
  const LeaderboardEntryView({
    required this.rank,
    required this.player,
    required this.score,
  });

  final int rank;
  final String player;
  final int score;
}

/// Port: global leaderboard by game and, for level-based games, by level
/// (backend §5.2.3, v0 `ILeaderboardGateway`). Fake until HTTP is approved.
abstract interface class ILeaderboardGateway {
  Future<List<LeaderboardEntryView>> top(String variantId, {String? levelId});
}

/// Error codes of [LeaderboardViewModel] failures.
abstract final class LeaderboardErrorCodes {
  static const String unavailable = 'leaderboard-unavailable';
}

/// Leaderboard view model with the v0 `LeaderboardViewModel` signature.
/// [levels] is added in the same style: the level filter needs the levels
/// of the chosen game.
class LeaderboardViewModel {
  LeaderboardViewModel({required this.levelCatalog, required this.gateway});

  final ILevelCatalog levelCatalog;
  final ILeaderboardGateway gateway;

  /// Top players of [gameId]; [levelId] null is the overall table.
  Future<Result<List<LeaderboardEntryView>, AppError>> load(
    String gameId,
    String? levelId,
  ) async {
    try {
      final entries = await gateway.top(gameId, levelId: levelId);
      return Success(List.unmodifiable(entries));
    } on Exception catch (error) {
      return Failure(
        AppError(LeaderboardErrorCodes.unavailable, error.toString()),
      );
    }
  }

  /// The levels of [gameId], to filter the table by level.
  Future<Result<List<LevelSlotView>, AppError>> levels(String gameId) async {
    try {
      return Success(List.unmodifiable(await levelCatalog.levelsOf(gameId)));
    } on Exception catch (error) {
      return Failure(
        AppError(LeaderboardErrorCodes.unavailable, error.toString()),
      );
    }
  }
}
