import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/progress_dto.dart';
import '../shared/adapter_errors.dart';
import '../storage/json_reading.dart';
import '../storage/key_value_store.dart';
import '../storage/owned_key_value_store.dart';

/// Keeps the player's progress on the device, one entry per game
/// (Repository).
///
/// Progress that cannot be read is a failure
/// ([AdapterErrors.unreadableData]), never an empty progress: saving over it
/// would delete what the player won.
///
/// The app gives it an [OwnedKeyValueStore], so each account has its own
/// progress.
final class LocalProgressRepository implements IProgressRepository {
  LocalProgressRepository(this._store);

  static const String _prefix = 'progress.';

  final IKeyValueStore _store;

  @override
  @useResult
  Future<Result<PlayerProgress, AppError>> load(GameId gameId) async {
    switch (await readSavedJson(_store, '$_prefix${gameId.value}')) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return Success(PlayerProgress.empty(gameId));
      case Success(value: Present(value: final json)):
        return switch (ProgressDto.fromJson(json)) {
          Failure(:final error) => Failure(error),
          Success(value: final dto) => Success(dto.toPlayerProgress()),
        };
    }
  }

  @override
  @useResult
  Future<Result<void, AppError>> save(PlayerProgress progress) => _store.write(
    '$_prefix${progress.gameId.value}',
    jsonEncode(ProgressDto.fromPlayerProgress(progress).toJson()),
  );

  /// Deletes the entry of [gameId] without reading it, so it also removes
  /// progress that cannot be read.
  @override
  @useResult
  Future<Result<void, AppError>> delete(GameId gameId) =>
      _store.delete('$_prefix${gameId.value}');

  @override
  @useResult
  Future<Result<List<PlayerProgress>, AppError>> loadAll() async {
    switch (await _store.keys()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final keys):
        final all = <PlayerProgress>[];
        for (final key in keys.where((key) => key.startsWith(_prefix))) {
          switch (await load(GameId(key.substring(_prefix.length)))) {
            case Failure(:final error):
              return Failure(error);
            case Success(value: final progress):
              all.add(progress);
          }
        }
        return Success(all);
    }
  }
}
