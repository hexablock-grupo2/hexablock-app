// Form rules for sign-in and registration. Errors are codes, never text:
// the screen translates them (layer 4).

enum FieldError {
  required,
  invalidEmail,
  usernameLength,
  usernameCharacters,
  passwordTooShort,
}

const int minUsernameLength = 3;
const int maxUsernameLength = 20;
const int minPasswordLength = 8;

final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final RegExp _usernameCharacters = RegExp(r'^[A-Za-z0-9_]+$');

FieldError? validateEmail(String value) {
  final email = value.trim();
  if (email.isEmpty) return FieldError.required;
  if (!_email.hasMatch(email)) return FieldError.invalidEmail;
  return null;
}

FieldError? validateUsername(String value) {
  final username = value.trim();
  if (username.isEmpty) return FieldError.required;
  if (username.length < minUsernameLength ||
      username.length > maxUsernameLength) {
    return FieldError.usernameLength;
  }
  if (!_usernameCharacters.hasMatch(username)) {
    return FieldError.usernameCharacters;
  }
  return null;
}

FieldError? validatePassword(String value) {
  if (value.isEmpty) return FieldError.required;
  if (value.length < minPasswordLength) return FieldError.passwordTooShort;
  return null;
}
