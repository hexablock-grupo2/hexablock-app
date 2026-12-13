import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/error_texts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../widgets/hexa_app_bar.dart';
import '../widgets/observed_builder.dart';

/// Which form the screen shows.
enum _Mode { login, register }

/// The account screen. Nobody logged in: sign in and register, in one form with
/// two modes. An account logged in: a note and the button to log out.
///
/// A field error comes from the view model's form rules and is translated
/// here. A failure from the server is shown by its code, never by the
/// server's own message.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.viewModel,
    required this.onSignedIn,
    this.initialRegister = false,
  });

  final LoginViewModel viewModel;

  /// Called once the player is signed in.
  final VoidCallback onSignedIn;

  /// Whether the screen starts on the registration form instead of sign in.
  final bool initialRegister;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  late _Mode _mode;

  /// The last failure of the server or the device, if any.
  AppError? _failure;

  /// Whether the field errors in the view model belong to the form on screen.
  /// They do not after a switch of mode, until the next submit.
  bool _showFieldErrors = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialRegister ? _Mode.register : _Mode.login;
    unawaited(widget.viewModel.open());
  }

  @override
  void dispose() {
    _email.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _setMode(_Mode mode) => setState(() {
    _mode = mode;
    _failure = null;
    _showFieldErrors = false;
  });

  Future<void> _submit() async {
    final viewModel = widget.viewModel;
    final answer = _mode == _Mode.register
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
    if (!mounted) {
      return;
    }
    switch (answer) {
      case Success():
        setState(() => _failure = null);
        widget.onSignedIn();
      case Failure(:final error):
        setState(() {
          _showFieldErrors = true;
          _failure =
              error == PresentationErrors.invalidForm ||
                  error == PresentationErrors.busy
              ? null
              : error;
        });
    }
  }

  Future<void> _logout() async {
    final answer = await widget.viewModel.logout();
    if (!mounted) {
      return;
    }
    setState(() {
      _failure = switch (answer) {
        Failure(:final error) when error != PresentationErrors.busy => error,
        _ => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: HexaAppBar(title: l10n.authTitle),
      body: SafeArea(
        top: false,
        child: ObservedBuilder(
          viewModel: widget.viewModel,
          builder: (context) {
            final state = widget.viewModel.state;
            if (!state.checked) {
              return const Center(child: CircularProgressIndicator());
            }
            return state.signedIn
                ? _account(context, l10n)
                : _form(context, l10n);
          },
        ),
      ),
    );
  }

  Widget _account(BuildContext context, AppLocalizations l10n) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final failure = _failure;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.authSignedIn,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: tokens.text),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.authLogoutNote,
          textAlign: TextAlign.center,
          style: TextStyle(color: tokens.hintText),
        ),
        if (failure != null) ...[
          const SizedBox(height: 16),
          _failureText(tokens, l10n, failure),
        ],
        const SizedBox(height: 24),
        _submitButton(
          key: const ValueKey('auth-logout'),
          tokens: tokens,
          l10n: l10n,
          onPressed: _logout,
          label: l10n.authLogout,
        ),
      ],
    );
  }

  Widget _failureText(
    HexaTheme tokens,
    AppLocalizations l10n,
    AppError failure,
  ) => Semantics(
    liveRegion: true,
    child: Text(
      errorText(l10n, failure),
      textAlign: TextAlign.center,
      style: TextStyle(color: tokens.errorText),
    ),
  );

  /// The big button of the screen. It is disabled, with a spinner, while a
  /// request is running.
  Widget _submitButton({
    required Key key,
    required HexaTheme tokens,
    required AppLocalizations l10n,
    required VoidCallback onPressed,
    required String label,
  }) {
    final busy = widget.viewModel.state.busy;
    return FilledButton(
      key: key,
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.onAccent,
        minimumSize: const Size.fromHeight(52),
      ),
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.onAccent,
                semanticsLabel: l10n.commonLoading,
              ),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }

  Widget _form(BuildContext context, AppLocalizations l10n) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final state = widget.viewModel.state;
    final errors = _showFieldErrors ? state.formErrors : FormErrors.none;
    final registering = _mode == _Mode.register;
    final failure = _failure;
    return ListView(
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
          showSelectedIcon: false,
          onSelectionChanged: (selection) => _setMode(selection.single),
        ),
        const SizedBox(height: 24),
        TextField(
          key: const ValueKey('auth-email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l10n.authEmail,
            errorText: _fieldText(l10n, errors.email),
            errorMaxLines: 2,
          ),
        ),
        if (registering) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('auth-username'),
            controller: _username,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.authUsername,
              errorText: _fieldText(l10n, errors.username),
              errorMaxLines: 2,
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('auth-password'),
          controller: _password,
          obscureText: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.authPassword,
            errorText: _fieldText(l10n, errors.password),
            errorMaxLines: 2,
          ),
          onSubmitted: (_) => state.busy ? null : _submit(),
        ),
        if (failure != null) ...[
          const SizedBox(height: 16),
          _failureText(tokens, l10n, failure),
        ],
        const SizedBox(height: 24),
        _submitButton(
          key: const ValueKey('auth-submit'),
          tokens: tokens,
          l10n: l10n,
          onPressed: _submit,
          label: registering ? l10n.authSubmitRegister : l10n.authSubmitLogin,
        ),
      ],
    );
  }

  static String? _fieldText(
    AppLocalizations l10n,
    Optional<FieldError> error,
  ) => switch (error) {
    Empty() => null,
    Present(value: final field) => switch (field) {
      FieldError.required => l10n.errorRequired,
      FieldError.invalidEmail => l10n.errorInvalidEmail,
      FieldError.usernameLength => l10n.errorUsernameLength(
        AccountFormRules.usernameMin,
        AccountFormRules.usernameMax,
      ),
      FieldError.usernameCharacters => l10n.errorUsernameCharacters,
      FieldError.passwordLength => l10n.errorPasswordLength(
        AccountFormRules.passwordMinBytes,
        AccountFormRules.passwordMaxBytes,
      ),
    },
  };
}
