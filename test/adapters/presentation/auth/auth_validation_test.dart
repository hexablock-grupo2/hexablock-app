import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/auth/auth_validation.dart';

void main() {
  test('should_require_email_when_it_is_blank', () {
    // Arrange
    const email = '   ';

    // Act
    final error = validateEmail(email);

    // Assert
    expect(error, FieldError.required);
  });

  test('should_reject_email_when_it_has_no_domain', () {
    // Arrange
    const emails = ['ana', 'ana@', 'ana@hexa', 'a na@hexa.dev'];

    // Act
    final errors = emails.map(validateEmail);

    // Assert
    expect(errors, everyElement(FieldError.invalidEmail));
  });

  test('should_accept_email_when_it_is_well_formed', () {
    // Arrange
    const email = ' ana.perez@hexablock.dev ';

    // Act
    final error = validateEmail(email);

    // Assert
    expect(error, isNull);
  });

  test('should_check_username_length_when_at_the_limits', () {
    // Arrange
    final values = ['ab', 'abc', 'a' * 20, 'a' * 21];

    // Act
    final errors = values.map(validateUsername).toList();

    // Assert
    expect(errors, [
      FieldError.usernameLength,
      null,
      null,
      FieldError.usernameLength,
    ]);
  });

  test('should_reject_username_when_it_has_forbidden_characters', () {
    // Arrange
    const username = 'ana-perez';

    // Act
    final error = validateUsername(username);

    // Assert
    expect(error, FieldError.usernameCharacters);
  });

  test('should_check_password_length_when_at_the_limit', () {
    // Arrange
    const values = ['', '1234567', '12345678'];

    // Act
    final errors = values.map(validatePassword).toList();

    // Assert
    expect(errors, [FieldError.required, FieldError.passwordTooShort, null]);
  });
}
