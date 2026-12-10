import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/fake_jwt.dart';

void main() {
  const uuid = '3f0c6b1e-8f5b-4a51-9d0e-2b8f4e0b7a11';

  group('accountIdOf', () {
    test('should_answer_the_user_id_when_the_token_has_it', () {
      // Arrange
      final token = fakeJwt({'userId': uuid, 'role': 'player'});

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional.of(uuid));
    });

    test('should_answer_the_subject_when_the_token_has_no_user_id', () {
      // Arrange
      final token = fakeJwt({'sub': uuid});

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional.of(uuid));
    });

    test('should_answer_empty_when_the_token_names_nobody', () {
      // Arrange
      final token = fakeJwt({'role': 'player'});

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional<String>.empty());
    });

    test('should_answer_empty_when_the_id_cannot_be_part_of_a_key', () {
      // Arrange
      final token = fakeJwt({'userId': 'ana.progress.'});

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional<String>.empty());
    });

    test('should_answer_empty_when_the_token_is_not_a_jwt', () {
      // Arrange
      const token = 'access-1';

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional<String>.empty());
    });

    test('should_answer_empty_when_the_payload_is_not_base64', () {
      // Arrange
      const token = 'head.p@yload.signature';

      // Act
      final id = accountIdOf(token);

      // Assert
      expect(id, const Optional<String>.empty());
    });
  });
}
