import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../observable_view_model.dart';
import '../presentation_errors.dart';
import '../views/forms.dart';
import 'account_form_rules.dart';

/// What the login and register screen draws.
@immutable
final class LoginState {
  const LoginState({
    required this.formErrors,
    required this.busy,
    required this.signedIn,
  });

  /// Nothing typed, nobody signed in.
  static const LoginState initial = LoginState(
    formErrors: FormErrors.none,
    busy: false,
    signedIn: false,
  );

  final FormErrors formErrors;

  /// Whether a request is running.
  final bool busy;

  /// Whether the player logged in or registered in this session.
  final bool signedIn;

  /// A copy with the given values changed. A value left out keeps the
  /// current one.
  LoginState copyWith({FormErrors? formErrors, bool? busy, bool? signedIn}) =>
      LoginState(
        formErrors: formErrors ?? this.formErrors,
        busy: busy ?? this.busy,
        signedIn: signedIn ?? this.signedIn,
      );

  @override
  bool operator ==(Object other) =>
      other is LoginState &&
      other.formErrors == formErrors &&
      other.busy == busy &&
      other.signedIn == signedIn;

  @override
  int get hashCode => Object.hash(formErrors, busy, signedIn);
}

/// The login and register screen.
///
/// A form with errors is not sent: the errors go to [state] and the action
/// fails with `invalid-form`. Server errors are answered as they come, for
/// the screen to translate.
final class LoginViewModel extends ObservableViewModel {
  LoginViewModel({
    required this._login,
    required this._register,
    required this._syncProgress,
  });

  final ICommandService<Login, void> _login;
  final ICommandService<RegisterUser, void> _register;
  final ICommandService<SyncProgress, void> _syncProgress;

  LoginState _state = LoginState.initial;

  LoginState get state => _state;

  /// Logs in, then merges the progress of the device with the account's.
  Future<Result<void, AppError>> login(LoginForm form) {
    final errors = FormErrors(
      email: AccountFormRules.email(form.email),
      password: AccountFormRules.existingPassword(form.password),
    );
    return _submit(errors, () => _logInAndSync(form.email, form.password));
  }

  /// Creates the account, logs in with the same credentials, then merges the
  /// progress.
  Future<Result<void, AppError>> register(RegisterForm form) {
    final errors = FormErrors(
      email: AccountFormRules.email(form.email),
      username: AccountFormRules.username(form.username),
      password: AccountFormRules.newPassword(form.password),
    );
    return _submit(errors, () async {
      final created = await _register.execute(
        RegisterUser(
          email: form.email.trim(),
          username: form.username,
          password: form.password,
        ),
      );
      if (created case Failure(:final error)) {
        return Failure(error);
      }
      return _logInAndSync(form.email, form.password);
    });
  }

  Future<Result<void, AppError>> _logInAndSync(
    String email,
    String password,
  ) async {
    final loggedIn = await _login.execute(
      Login(email: email.trim(), password: password),
    );
    if (loggedIn case Failure(:final error)) {
      return Failure(error);
    }
    // Best effort on purpose: the player is signed in even if the sync fails,
    // and the next sync will merge the progress.
    final _ = await _syncProgress.execute(const SyncProgress());
    return const Success(null);
  }

  Future<Result<void, AppError>> _submit(
    FormErrors errors,
    Future<Result<void, AppError>> Function() send,
  ) async {
    if (_state.busy) {
      return const Failure(PresentationErrors.busy);
    }
    if (errors.hasErrors) {
      _state = _state.copyWith(formErrors: errors);
      notifyListeners();
      return const Failure(PresentationErrors.invalidForm);
    }
    _state = _state.copyWith(formErrors: FormErrors.none, busy: true);
    notifyListeners();
    final Result<void, AppError> answer;
    try {
      answer = await send();
    } catch (_) {
      _state = _state.copyWith(busy: false);
      notifyListeners();
      rethrow;
    }
    _state = _state.copyWith(
      busy: false,
      signedIn: _state.signedIn || answer.isSuccess,
    );
    notifyListeners();
    return answer;
  }
}
