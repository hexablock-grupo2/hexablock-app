import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/fake_asset_reader.dart';
import '../support/level_fixtures.dart';

void main() {
  const fit = GameId('hexa-fit');
  const sort = GameId('hexa-sort');

  late FakeAssetReader assets;
  late AssetLevelSource source;

  setUp(() {
    assets = FakeAssetReader({});
    source = AssetLevelSource(assets);
  });

  void addFile(String path, LevelDto dto) =>
      assets.files[path] = levelFile(dto);

  group('AssetLevelSource', () {
    test(
      'should_read_the_levels_of_the_game_when_its_folder_has_files',
      () async {
        // Arrange
        addFile(
          'assets/levels/hexa-fit/hexa-fit-02.json',
          levelDto('hexa-fit-02', order: 2),
        );
        addFile(
          'assets/levels/hexa-fit/hexa-fit-01.json',
          levelDto('hexa-fit-01'),
        );

        // Act
        final levels = valueOf(await source.levelsOf(fit));

        // Assert
        expect(levels.map((level) => level.id), ['hexa-fit-01', 'hexa-fit-02']);
      },
    );

    test('should_keep_games_apart_when_several_folders_have_files', () async {
      // Arrange
      addFile(
        'assets/levels/hexa-fit/hexa-fit-01.json',
        levelDto('hexa-fit-01'),
      );
      addFile(
        'assets/levels/hexa-sort/hexa-sort-01.json',
        levelDto('hexa-sort-01', gameId: 'hexa-sort', section: sortSection()),
      );

      // Act
      final levels = valueOf(await source.levelsOf(sort));

      // Assert
      expect(levels.map((level) => level.id), ['hexa-sort-01']);
    });

    test('should_ignore_other_files_when_the_folder_has_a_readme', () async {
      // Arrange
      addFile(
        'assets/levels/hexa-fit/hexa-fit-01.json',
        levelDto('hexa-fit-01'),
      );
      assets.files['assets/levels/hexa-fit/README.md'] = '# not a level';

      // Act
      final levels = valueOf(await source.levelsOf(fit));

      // Assert
      expect(levels, hasLength(1));
    });

    test('should_answer_no_levels_when_the_game_has_no_folder', () async {
      // Arrange

      // Act
      final levels = valueOf(await source.levelsOf(const GameId('hexa-lines')));

      // Assert
      expect(levels, isEmpty);
    });

    test('should_read_from_the_given_root_when_one_is_set', () async {
      // Arrange
      assets.files['bundle/hexa-fit/hexa-fit-01.json'] = levelFile(
        levelDto('hexa-fit-01'),
      );

      // Act
      final levels = valueOf(
        await AssetLevelSource(assets, root: 'bundle').levelsOf(fit),
      );

      // Assert
      expect(levels, hasLength(1));
    });

    test('should_fail_invalid_level_when_a_file_is_not_json', () async {
      // Arrange
      assets.files['assets/levels/hexa-fit/hexa-fit-01.json'] = '{ not json';

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    test('should_fail_invalid_level_when_a_file_is_not_an_object', () async {
      // Arrange
      assets.files['assets/levels/hexa-fit/hexa-fit-01.json'] = '[1, 2]';

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    test('should_fail_invalid_level_when_a_file_misses_a_field', () async {
      // Arrange
      assets.files['assets/levels/hexa-fit/hexa-fit-01.json'] =
          '{"id": "hexa-fit-01"}';

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    test(
      'should_fail_invalid_level_when_a_file_belongs_to_another_game',
      () async {
        // Arrange
        addFile(
          'assets/levels/hexa-fit/hexa-sort-01.json',
          levelDto('hexa-sort-01', gameId: 'hexa-sort', section: sortSection()),
        );

        // Act
        final result = await source.levelsOf(fit);

        // Assert
        expect(errorOf(result).code, 'invalid-level');
      },
    );

    test('should_fail_invalid_level_when_two_files_share_an_id', () async {
      // Arrange
      addFile(
        'assets/levels/hexa-fit/hexa-fit-01.json',
        levelDto('hexa-fit-01'),
      );
      addFile(
        'assets/levels/hexa-fit/hexa-fit-01-copy.json',
        levelDto('hexa-fit-01', order: 2),
      );

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    test('should_fail_when_the_bundle_cannot_list_the_folder', () async {
      // Arrange
      assets.failLists = true;

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result), AdapterErrors.unexpected);
    });

    test('should_fail_when_the_bundle_cannot_read_a_file', () async {
      // Arrange
      addFile(
        'assets/levels/hexa-fit/hexa-fit-01.json',
        levelDto('hexa-fit-01'),
      );
      assets.failReads = true;

      // Act
      final result = await source.levelsOf(fit);

      // Assert
      expect(errorOf(result), AdapterErrors.unexpected);
    });

    test('should_succeed_without_reading_when_refresh_is_asked', () async {
      // Arrange
      assets.failLists = true;
      assets.failReads = true;

      // Act
      final result = await source.refresh(fit);

      // Assert
      expect(result.isSuccess, isTrue);
    });
  });
}
