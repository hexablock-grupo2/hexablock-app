import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

void main() {
  group('AdapterErrors', () {
    test('should_use_the_api_code_when_a_level_is_not_found', () {
      // Arrange

      // Act
      final error = AdapterErrors.levelNotFound;

      // Assert
      expect(error.code, 'level-not-found');
    });

    test('should_keep_the_message_when_a_level_is_invalid', () {
      // Arrange

      // Act
      final error = AdapterErrors.invalidLevel('hexa-fit-01: has no figure');

      // Assert
      expect(error.code, 'invalid-level');
      expect(error.message, 'hexa-fit-01: has no figure');
    });

    test('should_use_its_own_code_when_a_level_is_required', () {
      // Arrange

      // Act
      final error = AdapterErrors.levelRequired;

      // Assert
      expect(error.code, 'level-required');
    });
  });
}
