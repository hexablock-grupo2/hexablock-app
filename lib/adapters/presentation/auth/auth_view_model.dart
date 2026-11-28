import '../observable_view_model.dart';
import 'auth_validation.dart';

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

enum AuthMode { login, register }

/// Validation result of the form, one code per field (null = valid).
final class AuthFormErrors {
  const AuthFormErrors({this.email, this.username, this.password});

  final FieldError? email;
  final FieldError? username;
  final FieldError? password;

  bool get isEmpty => email == null && username == null && password == null;
}

/// Sign-in and registration view model.
class AuthViewModel extends ObservableViewModel {
  AuthViewModel({required this.gateway});

  final IAuthGateway gateway;

  AuthMode _mode = AuthMode.login;
  AuthFormErrors _errors = const AuthFormErrors();
  bool _submitting = false;
  AuthFailure? _failure;
  String? _signedInUser;

  AuthMode get mode => _mode;
  AuthFormErrors get errors => _errors;
  bool get submitting => _submitting;
  AuthFailure? get failure => _failure;

  /// Set after a successful sign-in or registration.
  String? get signedInUser => _signedInUser;

  void setMode(AuthMode mode) {
    _mode = mode;
    _errors = const AuthFormErrors();
    _failure = null;
    notify();
  }

  /// Validates the form and, only if it is valid, calls the gateway.
  /// [username] is ignored when signing in.
  Future<void> submit({
    required String email,
    required String password,
    String username = '',
  }) async {
    final registering = _mode == AuthMode.register;
    _failure = null;
    _errors = AuthFormErrors(
      email: validateEmail(email),
      username: registering ? validateUsername(username) : null,
      password: validatePassword(password),
    );
    if (!_errors.isEmpty || _submitting) {
      notify();
      return;
    }
    _submitting = true;
    notify();
    final outcome = registering
        ? await gateway.register(email.trim(), username.trim(), password)
        : await gateway.login(email.trim(), password);
    _submitting = false;
    switch (outcome) {
      case AuthSuccess(:final username):
        _signedInUser = username;
      case AuthRejected(:final failure):
        _failure = failure;
    }
    notify();
  }
}
