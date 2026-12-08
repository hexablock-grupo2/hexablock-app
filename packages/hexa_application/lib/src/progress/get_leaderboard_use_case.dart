import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'get_leaderboard.dart';
import 'leaderboard_entry.dart';
import 'leaderboard_gateway.dart';

/// The best entries of a leaderboard: of a level, or of the endless game.
///
/// A query that changes nothing, so it can be cached (a short-lived cache,
/// cleared after the player's scores are sent).
final class GetLeaderboardUseCase
    implements IQueryService<GetLeaderboard, List<LeaderboardEntry>> {
  GetLeaderboardUseCase(this._leaderboard);

  final ILeaderboardGateway _leaderboard;

  @override
  Future<Result<List<LeaderboardEntry>, AppError>> execute(
    GetLeaderboard query,
  ) => _leaderboard.top(query.gameId, query.level, query.limit);
}
