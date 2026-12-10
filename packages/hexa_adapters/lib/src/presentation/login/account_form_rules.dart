import 'dart:convert';

import 'package:hexa_common/hexa_common.dart';

import '../views/forms.dart';

/// The rules of the account forms. They are the server's rules, so a form
/// that passes here is not refused by the API for its shape.
abstract final class AccountFormRules {
  /// The shortest and longest username, in characters.
  static const int usernameMin = 3;
  static const int usernameMax = 20;

  /// The shortest and longest password, in UTF-8 bytes. The server counts
  /// bytes because it hashes the bytes, so "ñ" counts as two.
  static const int passwordMinBytes = 8;
  static const int passwordMaxBytes = 72;

  static final RegExp _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _usernameCharacters = RegExp(r'^[A-Za-z0-9_-]+$');

  /// The email is trimmed first, as the server does.
  static Optional<FieldError> email(String value) {
    final email = value.trim();
    if (email.isEmpty) {
      return const Optional.of(FieldError.required);
    }
    return _emailShape.hasMatch(email)
        ? const Optional.empty()
        : const Optional.of(FieldError.invalidEmail);
  }

  static Optional<FieldError> username(String value) {
    if (value.isEmpty) {
      return const Optional.of(FieldError.required);
    }
    if (!_usernameCharacters.hasMatch(value)) {
      return const Optional.of(FieldError.usernameCharacters);
    }
    return value.length < usernameMin || value.length > usernameMax
        ? const Optional.of(FieldError.usernameLength)
        : const Optional.empty();
  }

  /// A new password: 8 to 72 bytes.
  static Optional<FieldError> newPassword(String value) {
    if (value.isEmpty) {
      return const Optional.of(FieldError.required);
    }
    final bytes = utf8.encode(value).length;
    return bytes < passwordMinBytes || bytes > passwordMaxBytes
        ? const Optional.of(FieldError.passwordLength)
        : const Optional.empty();
  }

  /// The password of an existing account: only required, because the server
  /// answers a wrong one with the same error whatever its length.
  static Optional<FieldError> existingPassword(String value) => value.isEmpty
      ? const Optional.of(FieldError.required)
      : const Optional.empty();
}
