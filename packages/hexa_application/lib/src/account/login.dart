import 'package:meta/meta.dart';

/// Command: log in to the player's account.
///
/// [toString] is not overridden on purpose, so the password never ends up
/// in a log.
@immutable
final class Login {
  const Login({required this.email, required this.password});

  /// The account's email.
  final String email;

  /// The account's password.
  final String password;
}
