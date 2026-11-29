import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/auth/auth_validation.dart';
import '../../../adapters/presentation/auth/login_view_model.dart';
import '../../../adapters/presentation/common/app_error.dart';
import '../../../adapters/presentation/common/result.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';

/// Which form the account screen shows.
enum _Mode { login, register }

/// Sign-in and registration (backend §5.2.1) in one screen with two modes
/// (v0 `LoginScreen`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.viewModel,
    required this.onAuthenticated,
  });

  final LoginViewModel viewModel;
  final void Function(String username) onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.login;
  bool _submitting = false;

  /// Last failure returned by the view model, null when there is none.
  AppError? _error;

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _setMode(_Mode mode) => setState(() {
    _mode = mode;
    _error = null;
  });

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final viewModel = widget.viewModel;
    final result = _mode == _Mode.register
        ? await viewModel.register(
            RegisterForm(
              email: _email.text,
              username: _username.text,
              password: _password.text,
            ),
          )
        : await viewModel.login(
            LoginForm(email: _email.text, password: _password.text),
          );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = switch (result) {
        Success() => null,
        Failure(:final error) => error,
      };
    });
    final user = viewModel.signedInUser;
    if (result.isSuccess() && user != null) widget.onAuthenticated(user);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final registering = _mode == _Mode.register;
    final error = _error;
    final fields = error is InvalidFormError ? error : null;
    final failure = error is InvalidFormError ? null : error;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.authTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<_Mode>(
            segments: [
              ButtonSegment(value: _Mode.login, label: Text(l10n.authLogin)),
              ButtonSegment(
                value: _Mode.register,
                label: Text(l10n.authRegister),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => _setMode(s.single),
          ),
          const SizedBox(height: 24),
          TextField(
            key: const ValueKey('auth-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.authEmail,
              errorText: _errorText(l10n, fields?.email),
            ),
          ),
          if (registering) ...[
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('auth-username'),
              controller: _username,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.authUsername,
                errorText: _errorText(l10n, fields?.username),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('auth-password'),
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.authPassword,
              errorText: _errorText(l10n, fields?.password),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (failure != null) ...[
            const SizedBox(height: 16),
            Text(
              _failureText(l10n, failure),
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.colorFor('red')),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const ValueKey('auth-submit'),
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _submitting
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.onAccent,
                    ),
                  )
                : Text(
                    registering
                        ? l10n.authSubmitRegister
                        : l10n.authSubmitLogin,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
          ),
        ],
      ),
    );
  }

  static String? _errorText(AppLocalizations l10n, FieldError? error) =>
      switch (error) {
        null => null,
        FieldError.required => l10n.errorRequired,
        FieldError.invalidEmail => l10n.errorInvalidEmail,
        FieldError.usernameLength => l10n.errorUsernameLength(
          minUsernameLength,
          maxUsernameLength,
        ),
        FieldError.usernameCharacters => l10n.errorUsernameCharacters,
        FieldError.passwordTooShort => l10n.errorPasswordTooShort(
          minPasswordLength,
        ),
      };

  /// Translates a server failure by its code; unknown codes fall back to
  /// the connection message.
  static String _failureText(AppLocalizations l10n, AppError error) =>
      switch (error.code) {
        AuthErrorCodes.invalidCredentials => l10n.authInvalidCredentials,
        AuthErrorCodes.emailTaken => l10n.authEmailTaken,
        _ => l10n.authNetwork,
      };
}
