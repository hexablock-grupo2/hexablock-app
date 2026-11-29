import '../common/app_error.dart';
import '../common/result.dart';
import 'auth_gateway.dart';
import 'auth_validation.dart';

/// v0 `LoginForm`.
final class LoginForm {
  const LoginForm({required this.email, required this.password});

  final String email;
  final String password;
}

/// v0 `RegisterForm`.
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

/// Error codes of [LoginViewModel] failures.
abstract final class AuthErrorCodes {
  static const String invalidForm = 'invalid-form';
  static const String invalidCredentials = 'invalid-credentials';
  static const String emailTaken = 'email-taken';
  static const String network = 'network';
}

/// The form was not sent because some fields are invalid; one code per
/// field (null = valid), so the screen can show each message under its field.
final class InvalidFormError extends AppError {
  const InvalidFormError({this.email, this.username, this.password})
    : super(AuthErrorCodes.invalidForm, 'The form has invalid fields');

  final FieldError? email;
  final FieldError? username;
  final FieldError? password;

  bool get hasErrors => email != null || username != null || password != null;
}

/// Sign-in and registration view model with the v0 `LoginViewModel`
/// signatures. [signedInUser] is added in the same style so the app can
/// greet the player after a successful call.
class LoginViewModel {
  LoginViewModel({required this.gateway});

  final IAuthGateway gateway;
  String? _signedInUser;

  /// Name of the player after a successful [login] or [register].
  String? get signedInUser => _signedInUser;

  Future<Result<void, AppError>> login(LoginForm form) async {
    final invalid = InvalidFormError(
      email: validateEmail(form.email),
      password: validatePassword(form.password),
    );
    if (invalid.hasErrors) return Failure(invalid);
    return _handle(await gateway.login(form.email.trim(), form.password));
  }

  Future<Result<void, AppError>> register(RegisterForm form) async {
    final invalid = InvalidFormError(
      email: validateEmail(form.email),
      username: validateUsername(form.username),
      password: validatePassword(form.password),
    );
    if (invalid.hasErrors) return Failure(invalid);
    return _handle(
      await gateway.register(
        form.email.trim(),
        form.username.trim(),
        form.password,
      ),
    );
  }

  Result<void, AppError> _handle(AuthOutcome outcome) {
    switch (outcome) {
      case AuthSuccess(:final username):
        _signedInUser = username;
        return const Success(null);
      case AuthRejected(:final failure):
        return Failure(
          AppError(switch (failure) {
            AuthFailure.invalidCredentials => AuthErrorCodes.invalidCredentials,
            AuthFailure.emailTaken => AuthErrorCodes.emailTaken,
            AuthFailure.network => AuthErrorCodes.network,
          }, 'The server refused the request: ${failure.name}'),
        );
    }
  }
}
