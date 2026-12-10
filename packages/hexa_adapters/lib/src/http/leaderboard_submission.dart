import 'package:hexa_engine/hexa_engine.dart';

import '../dtos/result_submission_dto.dart';

/// Which results of one game go to its leaderboard, and with which fields
/// (Strategy), because each game's leaderboard accepts different ones.
abstract interface class ILeaderboardSubmission {
  /// The results to send for [progress]. Empty when there is nothing to
  /// send.
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress);
}
