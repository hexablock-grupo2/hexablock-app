// FAKE: no backend yet. Deterministic so the screens can be demoed and
// tested:
// - signing in with the password [wrongPassword] fails;
// - registering [takenEmail] fails because it already exists;
// - everything else succeeds. Nothing is stored.

import '../auth/auth_view_model.dart';

class FakeAuthGateway implements IAuthGateway {
  const FakeAuthGateway();

  static const String wrongPassword = 'wrong-password';
  static const String takenEmail = 'taken@hexablock.dev';

  @override
  Future<AuthOutcome> login(String email, String password) async =>
      password == wrongPassword
      ? const AuthRejected(AuthFailure.invalidCredentials)
      : AuthSuccess(email.split('@').first);

  @override
  Future<AuthOutcome> register(
    String email,
    String username,
    String password,
  ) async => email == takenEmail
      ? const AuthRejected(AuthFailure.emailTaken)
      : AuthSuccess(username);
}
