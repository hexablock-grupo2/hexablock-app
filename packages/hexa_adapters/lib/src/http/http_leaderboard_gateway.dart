import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/leaderboard_entry_dto.dart';
import '../dtos/result_submission_dto.dart';
import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../shared/serial_queue.dart';
import '../storage/key_value_store.dart';
import '../storage/owned_key_value_store.dart';
import '../storage/progress_owner.dart';
import 'api_limits.dart';
import 'api_request.dart';
import 'hexa_api_client.dart';
import 'leaderboard_submission.dart';
import 'sent_results_ledger.dart';

/// Layer 2's [ILeaderboardGateway] over the HexaBlock API (Gateway).
///
/// What each game sends comes from the [ILeaderboardSubmission] given for it,
/// so this class never asks which game it serves. A game with no submission
/// sends nothing.
///
/// [submit] serves one owner: its ledger is the owner's, and it sends nothing
/// while another account is logged in. [top] is public and serves anyone.
final class HttpLeaderboardGateway implements ILeaderboardGateway {
  HttpLeaderboardGateway({
    required this._api,
    required this._owner,
    required Map<GameId, ILeaderboardSubmission> submissions,
    required IKeyValueStore store,
  }) : _submissions = Map.unmodifiable(submissions),
       _ledger = SentResultsLedger(OwnedKeyValueStore.of(store, _owner));

  /// The API refuses a `limit` outside this range.
  static const int maxLimit = 100;

  /// The answers of the server that mean "this result is not acceptable": it
  /// would be refused again, so the result is skipped and the others still go.
  static const Set<String> _refusals = {
    'result-rejected',
    'validation-failed',
    'level-not-found',
    'unknown-game',
  };

  final HexaApiClient _api;
  final ProgressOwner _owner;
  final Map<GameId, ILeaderboardSubmission> _submissions;
  final SentResultsLedger _ledger;
  final SerialQueue _submits = SerialQueue();

  /// `GET /leaderboards/{gameId}`: public, so it sends no token. The value of
  /// each entry is its score, or its stars when it has no score (Hexa Fit).
  @override
  @useResult
  Future<Result<List<LeaderboardEntry>, AppError>> top(
    GameId gameId,
    Optional<LevelId> level,
    int limit,
  ) async {
    final result = await _api.send(
      ApiRequest(
        method: 'GET',
        segments: ['leaderboards', gameId.value],
        query: {
          'limit': '${limit.clamp(1, maxLimit)}',
          if (level case Present(value: final id)) 'levelId': id.value,
        },
      ),
    );
    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        if (value.json case Present(value: final List<dynamic> rows)) {
          final entries = <LeaderboardEntry>[];
          for (final row in rows) {
            switch (LeaderboardEntryDto.read(row)) {
              case Empty():
                return const Failure(AdapterErrors.invalidResponse);
              case Present(value: final dto):
                entries.add(dto.toEntry());
            }
          }
          return Success(entries);
        }
        return const Failure(AdapterErrors.invalidResponse);
    }
  }

  /// `POST /leaderboards/{gameId}/results`, once for each result that beats
  /// what was sent before.
  ///
  /// - A result is recorded as sent only after the server accepted it, so a
  ///   failed send is tried again by the next sync.
  /// - A result the server refuses for its content is skipped without
  ///   stopping the others, so one bad result never blocks the rest of the
  ///   games from syncing. It is not recorded.
  /// - Any other failure (no connection, no session, a server error) stops
  ///   and is answered. What was sent before it stays recorded.
  /// - Calls that overlap run one after the other, so a result is not sent
  ///   twice.
  @override
  @useResult
  Future<Result<void, AppError>> submit(PlayerProgress progress) =>
      _submits.add(() => _submit(progress));

  Future<Result<void, AppError>> _submit(PlayerProgress progress) async {
    final submission = _submissions[progress.gameId];
    if (submission == null) {
      return const Success(null);
    }
    final sent = await _ledger.read(progress.gameId);
    for (final result in submission.resultsOf(progress).map(_inRange)) {
      final key = switch (result.levelId) {
        Present(:final value) => value,
        Empty() => SentResultsLedger.endlessKey,
      };
      final value = switch ((result.score, result.stars)) {
        (Present(value: final points), _) => points,
        (_, Present(value: final count)) => count,
        _ => null,
      };
      if (value == null || (sent[key] ?? -1) >= value) {
        continue;
      }
      switch (await _post(result)) {
        case Failure(:final error) when _refusals.contains(error.code):
          continue;
        case Failure(:final error):
          return Failure(error);
        case Success():
          sent[key] = value;
          if (await _ledger.write(progress.gameId, sent) case Failure(
            :final error,
          )) {
            return Failure(error);
          }
      }
    }
    return const Success(null);
  }

  static ResultSubmissionDto _inRange(ResultSubmissionDto result) =>
      ResultSubmissionDto(
        gameId: result.gameId,
        levelId: result.levelId,
        outcome: result.outcome,
        score: switch (result.score) {
          Present(:final value) => Optional.of(ApiLimits.points(value)),
          Empty() => const Optional.empty(),
        },
        stars: switch (result.stars) {
          Present(:final value) => Optional.of(ApiLimits.stars(value)),
          Empty() => const Optional.empty(),
        },
      );

  Future<Result<void, AppError>> _post(ResultSubmissionDto result) async {
    final answer = await _api.send(
      ApiRequest(
        method: 'POST',
        segments: ['leaderboards', result.gameId, 'results'],
        authenticated: true,
        account: Optional.of(_owner.id),
        body: Optional.of(_bodyOf(result)),
      ),
    );
    return switch (answer) {
      Failure(:final error) => Failure(error),
      Success() => const Success(null),
    };
  }

  /// The JSON of [result]. A field without a value is left out, because the
  /// API refuses some of them even when they are `null` or `0`.
  static JsonMap _bodyOf(ResultSubmissionDto result) => {
    'gameId': result.gameId,
    if (result.levelId case Present(:final value)) 'levelId': value,
    'outcome': result.outcome.name,
    if (result.score case Present(:final value)) 'score': value,
    if (result.stars case Present(:final value)) 'stars': value,
  };
}
