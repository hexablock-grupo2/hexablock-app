import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_progress_dto.dart';
import '../dtos/progress_dto.dart';
import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../storage/progress_owner.dart';
import 'api_limits.dart';
import 'api_request.dart';
import 'hexa_api_client.dart';

/// Layer 2's [IRemoteProgressGateway] over the HexaBlock API (Gateway).
///
/// The server checks a push as one: a single entry it does not accept saves
/// nothing. So [push] only writes values inside the limits of the API
/// contract, and sends the progress in parts when the server refuses it.
///
/// It serves one owner: it sends nothing while another account is logged in.
final class HttpProgressGateway implements IRemoteProgressGateway {
  HttpProgressGateway(this._api, {required this._owner});

  final HexaApiClient _api;
  final ProgressOwner _owner;

  /// The most games one push may carry.
  static const int maxGames = 16;

  /// The most levels one game may carry.
  static const int maxLevels = 100;

  /// The answers of the server that mean "this progress is not acceptable":
  /// it would be refused again.
  static const Set<String> _refusals = {'validation-failed', 'unknown-game'};

  /// `GET /progress`. It fails with [AdapterErrors.invalidResponse] when the
  /// answer is not a list of progress entries.
  @override
  @useResult
  Future<Result<List<PlayerProgress>, AppError>> pull() async {
    final result = await _api.send(
      ApiRequest(
        method: 'GET',
        segments: const ['progress'],
        authenticated: true,
        account: Optional.of(_owner.id),
      ),
    );
    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        if (value.json case Present(value: final List<dynamic> entries)) {
          final all = <PlayerProgress>[];
          for (final entry in entries) {
            if (entry is! JsonMap) {
              return const Failure(AdapterErrors.invalidResponse);
            }
            switch (ProgressDto.fromJson(entry)) {
              case Failure():
                return const Failure(AdapterErrors.invalidResponse);
              case Success(:final value):
                all.add(value.toPlayerProgress());
            }
          }
          return Success(all);
        }
        return const Failure(AdapterErrors.invalidResponse);
    }
  }

  /// `PUT /progress`. The server answers 204 with no body.
  ///
  /// A game or a level that the server does not know makes it refuse
  /// everything. Then the games are sent one by one, and the levels of a
  /// refused game one by one, so only what is really refused is left out.
  /// Sending in parts is safe, because the server keeps the best of what it
  /// has and what it gets. It fails with the refusal when nothing was
  /// accepted. A refused game costs one request per level (and one for its
  /// score), because each level is sent on its own.
  @override
  @useResult
  Future<Result<void, AppError>> push(List<PlayerProgress> progress) =>
      _send(_entriesOf(progress));

  Future<Result<void, AppError>> _send(List<ProgressDto> entries) async {
    var answer = await _put(entries);
    if (!_isRefused(answer)) {
      return answer;
    }
    for (final part in _partsOf(entries)) {
      final partAnswer = await _send([part]);
      if (partAnswer.isSuccess) {
        answer = partAnswer;
      } else if (!_isRefused(partAnswer)) {
        return partAnswer;
      }
    }
    return answer;
  }

  static bool _isRefused(Result<void, AppError> answer) => switch (answer) {
    Failure(:final error) => _refusals.contains(error.code),
    Success() => false,
  };

  /// The parts of [entries]: its games, or, of a single game, its best score
  /// and each of its levels. Empty when it cannot be cut any more.
  static List<ProgressDto> _partsOf(List<ProgressDto> entries) {
    if (entries.length > 1) {
      return entries;
    }
    final parts = [
      for (final game in entries) ...[
        if (game.bestScore.isPresent)
          ProgressDto(
            gameId: game.gameId,
            bestScore: game.bestScore,
            levels: const [],
          ),
        for (final level in game.levels)
          ProgressDto(
            gameId: game.gameId,
            bestScore: const Optional.empty(),
            levels: [level],
          ),
      ],
    ];
    return parts.length > 1 ? parts : const [];
  }

  Future<Result<void, AppError>> _put(List<ProgressDto> entries) async {
    final result = await _api.send(
      ApiRequest(
        method: 'PUT',
        segments: const ['progress'],
        authenticated: true,
        account: Optional.of(_owner.id),
        body: Optional.of([for (final entry in entries) entry.toJson()]),
      ),
    );
    return switch (result) {
      Failure(:final error) => Failure(error),
      Success() => const Success(null),
    };
  }

  /// One entry per game, in the shape the API accepts: repeated games are
  /// merged, a score or a star count outside its range is brought inside it,
  /// and the lists are cut at the API's limits.
  static List<ProgressDto> _entriesOf(List<PlayerProgress> progress) {
    final byGame = <GameId, PlayerProgress>{};
    for (final entry in progress) {
      final seen = byGame[entry.gameId];
      byGame[entry.gameId] = seen == null ? entry : seen.merge(entry);
    }
    return [
      for (final entry in byGame.values.take(maxGames))
        _inRange(ProgressDto.fromPlayerProgress(entry)),
    ];
  }

  /// The levels are sorted by the text of their id and cut at [maxLevels], so
  /// the cut is by id text, not by play order: with more levels than that,
  /// the ones whose ids sort last are not sent.
  static ProgressDto _inRange(ProgressDto dto) {
    final levels = [
      for (final level in dto.levels)
        if (level.levelId.isNotEmpty)
          LevelProgressDto(
            levelId: level.levelId,
            completed: level.completed,
            best: _pointsInRange(level.best),
            stars: ApiLimits.stars(level.stars),
          ),
    ]..sort((a, b) => a.levelId.compareTo(b.levelId));
    return ProgressDto(
      gameId: dto.gameId,
      bestScore: _pointsInRange(dto.bestScore),
      levels: levels.take(maxLevels).toList(),
    );
  }

  static Optional<int> _pointsInRange(Optional<int> points) => switch (points) {
    Present(:final value) => Optional.of(ApiLimits.points(value)),
    Empty() => const Optional.empty(),
  };
}
