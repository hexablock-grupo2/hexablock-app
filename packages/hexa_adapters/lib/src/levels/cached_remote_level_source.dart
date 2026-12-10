import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import '../dtos/level_dto_json.dart';
import '../http/api_request.dart';
import '../http/api_response.dart';
import '../http/hexa_api_client.dart';
import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../storage/key_value_store.dart';
import 'level_reader.dart';
import 'level_source.dart';

/// The levels of the server, kept on the device: [refresh] asks the server
/// for them and saves the answer, and [levelsOf] reads what was saved, so the
/// game never waits for the network to list its levels.
///
/// - **Cheap refresh.** The server's `ETag` is saved with the levels and sent
///   back as `If-None-Match`; a `304` keeps what is saved.
/// - **Short wait.** The level screen refreshes first, so a refresh that
///   gets no answer in [defaultTimeout] counts as no connection.
/// - **Any failure keeps the saved levels.** A refresh that fails, for
///   whatever reason, changes nothing. With nothing saved, [levelsOf]
///   answers an empty list, not a failure, so [CompositeLevelSource] still
///   shows the bundled levels.
/// - **Newer levels are skipped.** A level written in a schema version the
///   level readers do not understand is not saved: the app cannot play it.
///   The `ETag` is not saved either, so an updated app asks again and gets it.
///
/// Saved under `levels.<game id>` and `levels-etag.<game id>`.
final class CachedRemoteLevelSource implements ILevelSource {
  CachedRemoteLevelSource({
    required this._api,
    required this._cache,
    this._timeout = defaultTimeout,
  });

  /// How long a refresh waits for the server.
  static const Duration defaultTimeout = Duration(seconds: 3);

  final HexaApiClient _api;
  final IKeyValueStore _cache;
  final Duration _timeout;

  /// The levels saved by the last successful refresh. Empty when there is
  /// none, or when what was saved cannot be read.
  @override
  @useResult
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId) async =>
      switch (await _saved(gameId)) {
        Failure(:final error) => Failure(error),
        Success(value: Present(:final value)) => Success(value),
        Success() => const Success([]),
      };

  /// `GET /games/{gameId}/levels`. It answers the failure of the request, or
  /// [AdapterErrors.invalidResponse] when the answer is not a list of levels
  /// of [gameId]; in both cases the saved levels stay as they were.
  @override
  @useResult
  Future<Result<void, AppError>> refresh(GameId gameId) async {
    final String? etag;
    switch (await _etagToSend(gameId)) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        etag = value;
    }
    final ApiResponse response;
    switch (await _ask(gameId, etag)) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        response = value;
    }
    if (response.status == 304) {
      return const Success(null);
    }
    switch (_read(response, gameId)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: (:final levels, :final skippedSome)):
        return _save(
          gameId,
          levels,
          skippedSome ? null : response.headers['etag'],
        );
    }
  }

  Future<Result<ApiResponse, AppError>> _ask(GameId gameId, String? etag) =>
      _api
          .send(
            ApiRequest(
              method: 'GET',
              segments: ['games', gameId.value, 'levels'],
              headers: {'if-none-match': ?etag},
            ),
          )
          .timeout(
            _timeout,
            onTimeout: () => const Failure(AdapterErrors.networkUnavailable),
          );

  /// The `ETag` to send: only when the levels it describes can be read, so a
  /// `304` never leaves the device with nothing.
  Future<Result<String?, AppError>> _etagToSend(GameId gameId) async {
    switch (await _saved(gameId)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Success(null);
      case Success():
        return switch (await _cache.read(_etagKey(gameId))) {
          Failure(:final error) => Failure(error),
          Success(value: Present(:final value)) => Success(value),
          Success() => const Success(null),
        };
    }
  }

  /// The saved levels, or empty when there are none or they cannot be read.
  Future<Result<Optional<List<LevelDto>>, AppError>> _saved(
    GameId gameId,
  ) async {
    final String text;
    switch (await _cache.read(_levelsKey(gameId))) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Success(Optional.empty());
      case Success(value: Present(:final value)):
        text = value;
    }
    try {
      if (jsonDecode(text) case final List<dynamic> items) {
        final levels = <LevelDto>[];
        for (final item in items) {
          if (item is! JsonMap) {
            return const Success(Optional.empty());
          }
          switch (LevelDtoJson.fromJson(item)) {
            case Failure():
              return const Success(Optional.empty());
            case Success(:final value):
              levels.add(value);
          }
        }
        return Success(Optional.of(levels));
      }
    } on FormatException {
      // Damaged text counts as nothing saved: the next refresh replaces it.
    }
    return const Success(Optional.empty());
  }

  /// The levels of [response] that this app can play, and whether it has some
  /// that this app cannot.
  Result<({List<LevelDto> levels, bool skippedSome}), AppError> _read(
    ApiResponse response,
    GameId gameId,
  ) {
    if (response.json case Present(value: final List<dynamic> items)) {
      final levels = <LevelDto>[];
      for (final item in items) {
        if (item is! JsonMap) {
          return const Failure(AdapterErrors.invalidResponse);
        }
        switch (LevelDtoJson.fromJson(item)) {
          case Failure():
            return const Failure(AdapterErrors.invalidResponse);
          case Success(:final value) when value.gameId != gameId.value:
            return const Failure(AdapterErrors.invalidResponse);
          case Success(:final value)
              when value.schemaVersion != supportedLevelSchema:
            continue;
          case Success(:final value):
            levels.add(value);
        }
      }
      return Success((
        levels: levels,
        skippedSome: levels.length < items.length,
      ));
    }
    return const Failure(AdapterErrors.invalidResponse);
  }

  /// Saves the levels first and the `ETag` after them: an `ETag` that is
  /// older than the levels only costs one more download.
  Future<Result<void, AppError>> _save(
    GameId gameId,
    List<LevelDto> levels,
    String? etag,
  ) async {
    final written = await _cache.write(
      _levelsKey(gameId),
      jsonEncode([for (final level in levels) level.toJson()]),
    );
    if (written case Failure(:final error)) {
      return Failure(error);
    }
    return etag == null
        ? _cache.delete(_etagKey(gameId))
        : _cache.write(_etagKey(gameId), etag);
  }

  static String _levelsKey(GameId gameId) => 'levels.${gameId.value}';

  static String _etagKey(GameId gameId) => 'levels-etag.${gameId.value}';
}
