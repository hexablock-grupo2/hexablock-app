/// Why the server refused a sign-in or registration.
enum AuthFailure { invalidCredentials, emailTaken, network }

sealed class AuthOutcome {
  const AuthOutcome();
}

final class AuthSuccess extends AuthOutcome {
  const AuthSuccess(this.username);

  final String username;
}

final class AuthRejected extends AuthOutcome {
  const AuthRejected(this.failure);

  final AuthFailure failure;
}

/// Port: the backend's authentication (v0 `IAuthGateway`). Implemented by a
/// fake until the HTTP client is approved; the real adapter also stores the
/// JWT tokens (v0 `IAuthTokenRepository`).
abstract interface class IAuthGateway {
  Future<AuthOutcome> login(String email, String password);
  Future<AuthOutcome> register(String email, String username, String password);
}
