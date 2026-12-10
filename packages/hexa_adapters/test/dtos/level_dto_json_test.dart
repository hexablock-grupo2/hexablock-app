import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/level_fixtures.dart';

void main() {
  JsonMap validJson() => {
    'id': 'hexa-sort-01',
    'gameId': 'hexa-sort',
    'order': 3,
    'schemaVersion': 1,
    'section': sortSection(),
  };

  group('LevelDtoJson', () {
    test('should_read_every_field_when_the_json_is_a_level', () {
      // Arrange
      final json = validJson();

      // Act
      final dto = valueOf(LevelDtoJson.fromJson(json));

      // Assert
      expect(dto.id, 'hexa-sort-01');
      expect(dto.gameId, 'hexa-sort');
      expect(dto.order, 3);
      expect(dto.schemaVersion, 1);
      expect(dto.section, sortSection());
    });

    test('should_write_the_same_json_when_a_level_is_read_back', () {
      // Arrange
      final dto = valueOf(LevelDtoJson.fromJson(validJson()));

      // Act
      final json = dto.toJson();

      // Assert
      expect(json, validJson());
    });

    for (final field in ['id', 'gameId', 'order', 'schemaVersion', 'section']) {
      test('should_fail_invalid_level_when_${field}_is_missing', () {
        // Arrange
        final json = validJson()..remove(field);

        // Act
        final result = LevelDtoJson.fromJson(json);

        // Assert
        expect(errorOf(result).code, 'invalid-level');
      });
    }

    test('should_fail_invalid_level_when_order_is_not_a_whole_number', () {
      // Arrange
      final json = validJson()..['order'] = '3';

      // Act
      final result = LevelDtoJson.fromJson(json);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    for (final order in [0, -1]) {
      test('should_fail_invalid_level_when_order_is_$order', () {
        // Arrange
        final json = validJson()..['order'] = order;

        // Act
        final result = LevelDtoJson.fromJson(json);

        // Assert
        expect(errorOf(result).code, 'invalid-level');
      });
    }

    test('should_fail_invalid_level_when_section_is_not_an_object', () {
      // Arrange
      final json = validJson()..['section'] = <dynamic>[];

      // Act
      final result = LevelDtoJson.fromJson(json);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });

    test('should_fail_invalid_level_when_id_is_empty', () {
      // Arrange
      final json = validJson()..['id'] = '';

      // Act
      final result = LevelDtoJson.fromJson(json);

      // Assert
      expect(errorOf(result).code, 'invalid-level');
    });
  });
}
