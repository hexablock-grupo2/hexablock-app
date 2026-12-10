import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// What the player typed to log in.
@immutable
final class LoginForm {
  const LoginForm({required this.email, required this.password});

  final String email;
  final String password;
}

/// What the player typed to create an account.
@immutable
final class RegisterForm {
  const RegisterForm({
    required this.email,
    required this.username,
    required this.password,
  });

  final String email;
  final String username;
  final String password;
}

/// Why a form field is not valid. The screen translates it.
enum FieldError {
  required,
  invalidEmail,
  usernameLength,
  usernameCharacters,
  passwordLength,
}

/// The error of each form field, if any.
@immutable
final class FormErrors {
  const FormErrors({
    this.email = const Optional.empty(),
    this.username = const Optional.empty(),
    this.password = const Optional.empty(),
  });

  /// A form without errors.
  static const FormErrors none = FormErrors();

  final Optional<FieldError> email;
  final Optional<FieldError> username;
  final Optional<FieldError> password;

  bool get hasErrors =>
      email.isPresent || username.isPresent || password.isPresent;
}
