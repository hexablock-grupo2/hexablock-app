import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import '../dtos/level_dto_json.dart';
import '../shared/adapter_errors.dart';
import '../shared/json_support.dart';
import 'asset_reader.dart';
import 'level_source.dart';

/// The levels bundled with the app: one JSON file per level, in the folder
/// `<root>/<game id>/`.
///
/// A new level is a new file. A file that is not a valid level, or that
/// belongs to another game, fails the whole list: a bundled mistake must be
/// seen, not skipped.
final class AssetLevelSource implements ILevelSource {
  AssetLevelSource(this._assets, {this._root = 'assets/levels'});

  final IAssetReader _assets;
  final String _root;

  @override
  @useResult
  Future<Result<List<LevelDto>, AppError>> levelsOf(GameId gameId) async {
    final List<String> paths;
    switch (await _assets.list('$_root/${gameId.value}')) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        paths = value.where((path) => path.endsWith('.json')).toList()..sort();
    }
    final levels = <LevelDto>[];
    for (final path in paths) {
      switch (await _readLevel(path, gameId)) {
        case Failure(:final error):
          return Failure(error);
        case Success(:final value):
          if (levels.any((level) => level.id == value.id)) {
            return Failure(
              AdapterErrors.invalidLevel('$path: the id ${value.id} is taken'),
            );
          }
          levels.add(value);
      }
    }
    return Success(levels);
  }

  /// Nothing to ask for: the bundled files do not change while the app runs.
  @override
  @useResult
  Future<Result<void, AppError>> refresh(GameId gameId) async =>
      const Success(null);

  Future<Result<LevelDto, AppError>> _readLevel(
    String path,
    GameId gameId,
  ) async {
    switch (await _assets.readText(path)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final text):
        switch (readJsonObject(text)) {
          case Empty():
            return Failure(
              AdapterErrors.invalidLevel('$path: not a JSON object'),
            );
          case Present(value: final json):
            return switch (LevelDtoJson.fromJson(json)) {
              Failure(:final error) => Failure(
                AdapterErrors.invalidLevel('$path: ${error.message}'),
              ),
              Success(:final value) when value.gameId != gameId.value =>
                Failure(
                  AdapterErrors.invalidLevel(
                    '$path: belongs to ${value.gameId}, not to ${gameId.value}',
                  ),
                ),
              Success(:final value) => Success(value),
            };
        }
    }
  }
}
