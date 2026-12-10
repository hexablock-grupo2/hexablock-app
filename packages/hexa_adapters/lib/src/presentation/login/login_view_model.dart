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
    required this.checked,
  });

  /// Nothing typed, nobody signed in, and not yet asked whether anybody is.
  static const LoginState initial = LoginState(
    formErrors: FormErrors.none,
    busy: false,
    signedIn: false,
    checked: false,
  );

  final FormErrors formErrors;

  /// Whether a request is running.
  final bool busy;

  /// Whether an account is logged in on this device. Only meaningful once
  /// [checked] is true.
  final bool signedIn;

  /// Whether [signedIn] was read from the device since the screen opened.
  final bool checked;

  /// A copy with the given values changed. A value left out keeps the
  /// current one.
  LoginState copyWith({
    FormErrors? formErrors,
    bool? busy,
    bool? signedIn,
    bool? checked,
  }) => LoginState(
    formErrors: formErrors ?? this.formErrors,
    busy: busy ?? this.busy,
    signedIn: signedIn ?? this.signedIn,
    checked: checked ?? this.checked,
  );

  @override
  bool operator ==(Object other) =>
      other is LoginState &&
      other.formErrors == formErrors &&
      other.busy == busy &&
      other.signedIn == signedIn &&
      other.checked == checked;

  @override
  int get hashCode => Object.hash(formErrors, busy, signedIn, checked);
}

/// The account screen: the login and register form, or, when an account is
/// logged in, the way to log out.
///
/// A form with errors is not sent: the errors go to [state] and the action
/// fails with `invalid-form`. Server errors are answered as they come, for
/// the screen to translate.
final class LoginViewModel extends ObservableViewModel {
  LoginViewModel({
    required this._login,
    required this._register,
    required this._syncProgress,
    required this._logout,
    required this._getAuthStatus,
  });

  final ICommandService<Login, void> _login;
  final ICommandService<RegisterUser, void> _register;
  final ICommandService<SyncProgress, void> _syncProgress;
  final ICommandService<Logout, void> _logout;
  final IQueryService<GetAuthStatus, bool> _getAuthStatus;

  LoginState _state = LoginState.initial;

  LoginState get state => _state;

  /// Grows with every [open] and with every login or logout that works. The
  /// answer of an [open] is used only if the number is still the one it
  /// started with: otherwise something newer has already said who is logged
  /// in.
  int _statusVersion = 0;

  /// Reads from the device whether an account is logged in. The screen waits
  /// for it ([LoginState.checked]) before it offers a form or a logout. If
  /// the device cannot answer, or the query fails, nobody is taken to be
  /// logged in. It never throws.
  Future<void> open() async {
    final version = ++_statusVersion;
    _state = _state.copyWith(checked: false);
    notifyListeners();
    var signedIn = false;
    try {
      final answer = await _getAuthStatus.execute(const GetAuthStatus());
      if (answer case Success(:final value)) {
        signedIn = value;
      }
    } on Object {
      // A failing query is taken as signed out: the screen must not wait for
      // ever, and a form is a safe thing to show.
      signedIn = false;
    }
    if (version == _statusVersion) {
      _state = _state.copyWith(checked: true, signedIn: signedIn);
      notifyListeners();
    }
  }

  /// Deletes this device's tokens. It does not touch the network, so it works
  /// offline, and the progress on the device stays.
  Future<Result<void, AppError>> logout() async {
    if (_state.busy) {
      return const Failure(PresentationErrors.busy);
    }
    _state = _state.copyWith(busy: true);
    notifyListeners();
    try {
      final answer = await _logout.execute(const Logout());
      if (answer.isSuccess) {
        _statusVersion++;
        _state = _state.copyWith(signedIn: false, checked: true);
      }
      return answer;
    } finally {
      _state = _state.copyWith(busy: false);
      notifyListeners();
    }
  }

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
    if (answer.isSuccess) {
      _statusVersion++;
      _state = _state.copyWith(busy: false, signedIn: true, checked: true);
    } else {
      _state = _state.copyWith(busy: false);
    }
    notifyListeners();
    return answer;
  }
}
