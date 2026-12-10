import 'dart:io';
import 'dart:isolate';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';

/// Reads the real level files of the repository from the disk.
final class DiskAssetReader implements IAssetReader {
  @override
  Future<Result<List<String>, AppError>> list(String folder) async {
    final directory = Directory(folder);
    if (!directory.existsSync()) {
      return const Success([]);
    }
    return Success([
      for (final entity in directory.listSync())
        if (entity is File) entity.path,
    ]);
  }

  @override
  Future<Result<String, AppError>> readText(String path) async =>
      Success(File(path).readAsStringSync());
}

/// The `assets/levels` folder of the repository, found from the package's
/// `.dart_tool/package_config.json`, so it does not depend on the working
/// directory.
Future<String> shippedLevelsFolder() async {
  final config = await Isolate.packageConfig;
  final packageFolder = File.fromUri(config!).parent.parent;
  return '${packageFolder.path}/../../assets/levels';
}

void main() {
  const fit = GameId('hexa-fit');
  const sort = GameId('hexa-sort');
  final startedAt = DateTime.utc(2026, 12, 10);

  late ILevelSource source;

  setUp(() async {
    source = AssetLevelSource(
      DiskAssetReader(),
      root: await shippedLevelsFolder(),
    );
  });

  group('shipped levels', () {
    // Test ID: should_build_every_shipped_level_when_level_files_are_read
    test(
      'should_build_every_shipped_level_when_level_files_are_read',
      () async {
        // Arrange
        final fitProvider = LevelGameFactoryProvider(
          gameId: fit,
          source: source,
          reader: const FitLevelReader(),
          build: HexaFitFactory.new,
        );
        final sortProvider = LevelGameFactoryProvider(
          gameId: sort,
          source: source,
          reader: const SortLevelReader(),
          build: HexaSortFactory.new,
        );
        final fitLevels = valueOf(await source.levelsOf(fit));
        final sortLevels = valueOf(await source.levelsOf(sort));

        // Act
        final fitSessions = [
          for (final level in fitLevels)
            valueOf(
              await fitProvider.factoryFor(Optional.of(LevelId(level.id))),
            ).createSession(1, startedAt),
        ];
        final sortSessions = [
          for (final level in sortLevels)
            valueOf(
              await sortProvider.factoryFor(Optional.of(LevelId(level.id))),
            ).createSession(1, startedAt),
        ];

        // Assert
        expect(fitSessions, hasLength(15));
        expect(sortSessions, hasLength(10));
      },
    );

    test(
      'should_list_levels_from_one_in_play_order_when_files_are_read',
      () async {
        // Arrange
        final repository = LevelRepository(source);

        // Act
        final fitRefs = valueOf(await repository.levelsOf(fit));
        final sortRefs = valueOf(await repository.levelsOf(sort));

        // Assert
        expect(
          fitRefs.map((ref) => ref.order),
          List.generate(15, (i) => i + 1),
        );
        expect(
          sortRefs.map((ref) => ref.order),
          List.generate(10, (i) => i + 1),
        );
      },
    );

    test('should_name_each_level_after_its_file_when_files_are_read', () async {
      // Arrange
      final root = await shippedLevelsFolder();

      // Act
      final levels = valueOf(await source.levelsOf(fit));

      // Assert
      for (final level in levels) {
        expect(File('$root/hexa-fit/${level.id}.json').existsSync(), isTrue);
      }
    });

    test('should_find_no_levels_when_a_game_has_none', () async {
      // Arrange

      // Act
      final levels = valueOf(await source.levelsOf(const GameId('hexa-lines')));

      // Assert
      expect(levels, isEmpty);
    });
  });
}
