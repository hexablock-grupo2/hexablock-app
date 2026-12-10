import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/level_fixtures.dart';

void main() {
  const reader = SortLevelReader();

  LevelDto sortDto({JsonMap? section, int schemaVersion = 1}) => levelDto(
    'hexa-sort-01',
    gameId: 'hexa-sort',
    schemaVersion: schemaVersion,
    section: section ?? sortSection(),
  );

  InvalidLevel failureOf(Result<SortLevel, InvalidLevel> result) =>
      switch (result) {
        Failure(:final error) => error,
        Success() => throw StateError('Expected an invalid level'),
      };

  group('SortLevelReader', () {
    test('should_build_sort_level_when_section_is_valid', () {
      // Arrange
      final dto = sortDto();

      // Act
      final result = reader.read(dto);

      // Assert
      final level = switch (result) {
        Success(:final value) => value,
        Failure(:final error) => throw StateError('Expected a level: $error'),
      };
      expect(level.id, const LevelId('hexa-sort-01'));
      expect(level.radius, 2);
      expect(level.goals, 1);
      expect(level.colors, [TileColor.red, TileColor.blue]);
    });

    for (final field in ['radius', 'goals', 'colors']) {
      test('should_fail_invalid_level_when_${field}_is_missing', () {
        // Arrange
        final section = sortSection()..remove(field);

        // Act
        final result = reader.read(sortDto(section: section));

        // Assert
        expect(failureOf(result).message, contains(field));
      });
    }

    test('should_fail_invalid_level_when_a_colour_is_unknown', () {
      // Arrange
      final section = sortSection()..['colors'] = ['red', 'pink'];

      // Act
      final result = reader.read(sortDto(section: section));

      // Assert
      expect(failureOf(result).message, contains('colour'));
    });

    test('should_fail_invalid_level_when_a_colour_is_not_text', () {
      // Arrange
      final section = sortSection()..['colors'] = ['red', 3];

      // Act
      final result = reader.read(sortDto(section: section));

      // Assert
      expect(failureOf(result).message, contains('colour'));
    });

    test('should_fail_invalid_level_when_only_one_colour_is_given', () {
      // Arrange
      final section = sortSection()..['colors'] = ['red'];

      // Act
      final result = reader.read(sortDto(section: section));

      // Assert
      expect(failureOf(result).message, contains('two colours'));
    });

    test('should_fail_invalid_level_when_goals_is_zero', () {
      // Arrange
      final section = sortSection()..['goals'] = 0;

      // Act
      final result = reader.read(sortDto(section: section));

      // Assert
      expect(failureOf(result).message, contains('goal'));
    });

    test('should_fail_invalid_level_when_the_schema_is_not_supported', () {
      // Arrange
      final dto = sortDto(schemaVersion: 9);

      // Act
      final result = reader.read(dto);

      // Assert
      expect(failureOf(result).message, contains('schema version 9'));
    });
  });
}
