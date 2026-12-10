import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_progress_dto.dart';
import '../dtos/progress_dto.dart';
import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import 'api_request.dart';
import 'hexa_api_client.dart';

/// Layer 2's [IRemoteProgressGateway] over the HexaBlock API (Gateway).
///
/// The server checks the whole push as one: a single entry it does not
/// accept saves nothing. So [push] only writes values inside the limits of
/// the API contract.
final class HttpProgressGateway implements IRemoteProgressGateway {
  HttpProgressGateway(this._api);

  final HexaApiClient _api;

  /// The most games one push may carry.
  static const int maxGames = 16;

  /// The most levels one game may carry.
  static const int maxLevels = 100;

  /// The most stars a level may carry.
  static const int maxStars = 3;

  /// The biggest score the server stores (a signed 32-bit integer).
  static const int maxPoints = 2147483647;

  /// `GET /progress`. It fails with [AdapterErrors.invalidResponse] when the
  /// answer is not a list of progress entries.
  @override
  @useResult
  Future<Result<List<PlayerProgress>, AppError>> pull() async {
    final result = await _api.send(
      const ApiRequest(
        method: 'GET',
        segments: ['progress'],
        authenticated: true,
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
  @override
  @useResult
  Future<Result<void, AppError>> push(List<PlayerProgress> progress) async {
    final result = await _api.send(
      ApiRequest(
        method: 'PUT',
        segments: const ['progress'],
        authenticated: true,
        body: Optional.of(_entriesOf(progress)),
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
  static List<JsonMap> _entriesOf(List<PlayerProgress> progress) {
    final byGame = <GameId, PlayerProgress>{};
    for (final entry in progress) {
      final seen = byGame[entry.gameId];
      byGame[entry.gameId] = seen == null ? entry : seen.merge(entry);
    }
    return [
      for (final entry in byGame.values.take(maxGames))
        _inRange(ProgressDto.fromPlayerProgress(entry)).toJson(),
    ];
  }

  static ProgressDto _inRange(ProgressDto dto) {
    final levels = [
      for (final level in dto.levels)
        if (level.levelId.isNotEmpty)
          LevelProgressDto(
            levelId: level.levelId,
            completed: level.completed,
            best: _pointsInRange(level.best),
            stars: level.stars.clamp(0, maxStars),
          ),
    ]..sort((a, b) => a.levelId.compareTo(b.levelId));
    return ProgressDto(
      gameId: dto.gameId,
      bestScore: _pointsInRange(dto.bestScore),
      levels: levels.take(maxLevels).toList(),
    );
  }

  static Optional<int> _pointsInRange(Optional<int> points) => switch (points) {
    Present(:final value) => Optional.of(value.clamp(0, maxPoints)),
    Empty() => const Optional.empty(),
  };
}
