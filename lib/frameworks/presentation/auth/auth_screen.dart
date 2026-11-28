import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/auth/auth_validation.dart';
import '../../../adapters/presentation/auth/auth_view_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/hexa_theme.dart';
import '../view_model_notifier.dart';
import '../widgets/hexa_app_bar.dart';

/// Sign-in and registration (backend §5.2.1) in one screen with two modes.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.viewModel,
    required this.onAuthenticated,
  });

  final AuthViewModel viewModel;
  final void Function(String username) onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final ViewModelNotifier _notifier;
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _notifier = ViewModelNotifier(widget.viewModel)..addListener(_onChanged);
  }

  @override
  void dispose() {
    _notifier.dispose();
    _email.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _onChanged() {
    final user = widget.viewModel.signedInUser;
    if (user == null || _reported) return;
    _reported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAuthenticated(user);
    });
  }

  void _submit() => widget.viewModel.submit(
    email: _email.text,
    username: _username.text,
    password: _password.text,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Scaffold(
      appBar: HexaAppBar(title: l10n.authTitle),
      body: ListenableBuilder(
        listenable: _notifier,
        builder: (context, _) {
          final viewModel = widget.viewModel;
          final registering = viewModel.mode == AuthMode.register;
          final errors = viewModel.errors;
          final failure = viewModel.failure;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<AuthMode>(
                segments: [
                  ButtonSegment(
                    value: AuthMode.login,
                    label: Text(l10n.authLogin),
                  ),
                  ButtonSegment(
                    value: AuthMode.register,
                    label: Text(l10n.authRegister),
                  ),
                ],
                selected: {viewModel.mode},
                onSelectionChanged: (s) => viewModel.setMode(s.single),
              ),
              const SizedBox(height: 24),
              TextField(
                key: const ValueKey('auth-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.authEmail,
                  errorText: _errorText(l10n, errors.email),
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
                    errorText: _errorText(l10n, errors.username),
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
                  errorText: _errorText(l10n, errors.password),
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
                onPressed: viewModel.submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: viewModel.submitting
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
          );
        },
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

  static String _failureText(AppLocalizations l10n, AuthFailure failure) =>
      switch (failure) {
        AuthFailure.invalidCredentials => l10n.authInvalidCredentials,
        AuthFailure.emailTaken => l10n.authEmailTaken,
        AuthFailure.network => l10n.authNetwork,
      };
}
