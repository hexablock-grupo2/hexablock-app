import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/l10n/error_texts.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_en.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_es.dart';

void main() {
  final english = AppLocalizationsEn();
  final spanish = AppLocalizationsEs();

  const serverCodes = {
    'invalid-credentials': 'Wrong email or password.',
    'email-taken': 'That email is already registered.',
    'username-taken': 'That username is already taken.',
    'validation-failed':
        'The server did not accept these data. Check the '
        'fields.',
    'network-unavailable': 'No connection. Try again.',
    'offline': 'This build has no server.',
    'unauthenticated': 'Your session expired. Sign in again.',
  };

  test('should_translate_the_code_when_the_server_answers_a_known_error', () {
    // Arrange
    final errors = {
      for (final code in serverCodes.keys) code: AppError(code, 'raw text'),
    };

    // Act
    final texts = {
      for (final entry in errors.entries)
        entry.key: errorText(english, entry.value),
    };

    // Assert
    expect(texts, serverCodes);
  });

  test('should_never_show_the_raw_message_when_the_code_is_unknown', () {
    // Arrange
    const error = AppError('http-500', 'Internal stack trace: line 42');

    // Act
    final text = errorText(english, error);

    // Assert
    expect(text, 'Something went wrong. Try again.');
    expect(text, isNot(contains('stack trace')));
  });

  test('should_translate_to_spanish_when_the_language_is_spanish', () {
    // Arrange
    const error = AppError('email-taken', 'Email already used');

    // Act
    final text = errorText(spanish, error);

    // Assert
    expect(text, 'Ese correo ya está registrado.');
  });

  test('should_answer_null_when_the_code_has_no_text_of_its_own', () {
    // Arrange
    const error = AppError('cell-not-empty', 'The cell is taken.');

    // Act
    final text = errorTextOrNull(english, error);

    // Assert
    expect(text, isNull);
  });

  test('should_translate_the_storage_and_saved_game_failures', () {
    // Arrange
    const storage = AppError.storageUnavailable();
    const none = AppError.noActiveGame();

    // Act
    final texts = [errorText(english, storage), errorText(english, none)];

    // Assert
    expect(texts, [
      'The device could not save the data. Free some space and try again.',
      'There is no saved game.',
    ]);
  });
}
