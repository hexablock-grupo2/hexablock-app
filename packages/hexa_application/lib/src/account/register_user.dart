import 'package:meta/meta.dart';

/// Command: create an account.
///
/// [toString] is not overridden on purpose, so the password never ends up
/// in a log.
@immutable
final class RegisterUser {
  const RegisterUser({
    required this.email,
    required this.username,
    required this.password,
  });

  /// The account's email.
  final String email;

  /// The name shown in the leaderboards.
  final String username;

  /// The account's password.
  final String password;
}
