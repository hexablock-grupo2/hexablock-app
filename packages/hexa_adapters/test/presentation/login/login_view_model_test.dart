import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../../support/fake_game.dart';
import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';

ScriptedCommand<T, void> _ok<T>() =>
    ScriptedCommand<T, void>.answering(const Success(null));

ScriptedCommand<T, void> _fails<T>(AppError error) =>
    ScriptedCommand<T, void>.answering(Failure(error));

/// The three use cases of the login screen.
final class _Rig {
  _Rig({
    ScriptedCommand<Login, void>? login,
    ScriptedCommand<RegisterUser, void>? register,
    ScriptedCommand<SyncProgress, void>? sync,
  }) : login = login ?? _ok(),
       register = register ?? _ok(),
       sync = sync ?? _ok();

  final ScriptedCommand<Login, void> login;
  final ScriptedCommand<RegisterUser, void> register;
  final ScriptedCommand<SyncProgress, void> sync;

  LoginViewModel viewModel() =>
      LoginViewModel(login: login, register: register, syncProgress: sync);
}

RegisterForm _registration({
  String email = 'ana@example.com',
  String username = 'ana_01',
  String password = 'correct-horse',
}) => RegisterForm(email: email, username: username, password: password);

void main() {
  group('LoginViewModel register form rules', () {
    test('should_reject_password_when_73_utf8_bytes', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();
      // 36 two-byte characters and one ASCII character: 37 characters, 73 bytes.
      final password = '${'ñ' * 36}a';

      // Act
      final result = await viewModel.register(
        _registration(password: password),
      );

      // Assert
      expect(errorOf(result), PresentationErrors.invalidForm);
      expect(
        viewModel.state.formErrors.password,
        const Optional.of(FieldError.passwordLength),
      );
      expect(rig.register.calls, 0);
    });

    test('should_accept_password_when_72_utf8_bytes', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(
        _registration(password: 'ñ' * 36),
      );

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_accept_password_when_72_ascii_characters', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(
        _registration(password: 'a' * 72),
      );

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_reject_password_when_7_bytes', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(
        _registration(password: 'abc1234'),
      );

      // Assert
      expect(errorOf(result), PresentationErrors.invalidForm);
      expect(
        viewModel.state.formErrors.password,
        const Optional.of(FieldError.passwordLength),
      );
    });

    test('should_accept_password_when_8_bytes_with_fewer_characters', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(_registration(password: 'ññññ'));

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_accept_username_when_it_has_hyphen_and_underscore', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(
        _registration(username: 'ana-the_1'),
      );

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_reject_username_when_shorter_than_3', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      await viewModel.register(_registration(username: 'ab'));

      // Assert
      expect(
        viewModel.state.formErrors.username,
        const Optional.of(FieldError.usernameLength),
      );
    });

    test('should_reject_username_when_longer_than_20', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      await viewModel.register(_registration(username: 'a' * 21));

      // Assert
      expect(
        viewModel.state.formErrors.username,
        const Optional.of(FieldError.usernameLength),
      );
    });

    test('should_accept_username_when_exactly_20_characters', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final result = await viewModel.register(
        _registration(username: 'a' * 20),
      );

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_reject_username_when_it_has_other_characters', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      await viewModel.register(_registration(username: 'ana pérez'));

      // Assert
      expect(
        viewModel.state.formErrors.username,
        const Optional.of(FieldError.usernameCharacters),
      );
    });

    test('should_require_every_field_when_form_is_empty', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      await viewModel.register(
        const RegisterForm(email: '', username: '', password: ''),
      );

      // Assert
      const required = Optional.of(FieldError.required);
      expect(viewModel.state.formErrors.email, required);
      expect(viewModel.state.formErrors.username, required);
      expect(viewModel.state.formErrors.password, required);
    });

    test('should_reject_email_when_it_has_no_domain_dot', () async {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      await viewModel.register(_registration(email: 'ana@example'));

      // Assert
      expect(
        viewModel.state.formErrors.email,
        const Optional.of(FieldError.invalidEmail),
      );
    });
  });

  group('LoginViewModel register', () {
    test(
      'should_log_in_with_same_credentials_then_sync_when_registered',
      () async {
        // Arrange
        final rig = _Rig();
        final viewModel = rig.viewModel();

        // Act
        final result = await viewModel.register(_registration());

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.register.requests.single.username, 'ana_01');
        expect(rig.login.requests.single.email, 'ana@example.com');
        expect(rig.login.requests.single.password, 'correct-horse');
        expect(rig.sync.calls, 1);
        expect(viewModel.state.signedIn, isTrue);
      },
    );

    test('should_not_log_in_when_registration_fails', () async {
      // Arrange
      const taken = AppError('email-taken', 'Taken.');
      final rig = _Rig(register: _fails(taken));
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.register(_registration());

      // Assert
      expect(errorOf(result), taken);
      expect(rig.login.calls, 0);
      expect(viewModel.state.signedIn, isFalse);
      expect(viewModel.state.busy, isFalse);
    });

    test(
      'should_answer_login_error_when_login_after_registration_fails',
      () async {
        // Arrange
        const error = AdapterErrors.networkUnavailable;
        final rig = _Rig(login: _fails(error));
        final viewModel = rig.viewModel();

        // Act
        final result = await viewModel.register(_registration());

        // Assert
        expect(errorOf(result), error);
        expect(rig.sync.calls, 0);
        expect(viewModel.state.signedIn, isFalse);
      },
    );
  });

  group('LoginViewModel login', () {
    test('should_sign_in_and_sync_when_credentials_are_accepted', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.login(
        const LoginForm(email: ' Ana@Example.com ', password: 'x'),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.login.requests.single.email, 'Ana@Example.com');
      expect(rig.sync.calls, 1);
      expect(viewModel.state.signedIn, isTrue);
    });

    test('should_not_check_password_length_when_logging_in', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.login(
        const LoginForm(email: 'ana@example.com', password: 'abc'),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.login.calls, 1);
    });

    test('should_not_send_when_login_form_has_errors', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.login(
        const LoginForm(email: 'nope', password: ''),
      );

      // Assert
      expect(errorOf(result), PresentationErrors.invalidForm);
      expect(rig.login.calls, 0);
      expect(
        viewModel.state.formErrors.email,
        const Optional.of(FieldError.invalidEmail),
      );
      expect(
        viewModel.state.formErrors.password,
        const Optional.of(FieldError.required),
      );
    });

    test('should_clear_form_errors_when_next_submission_is_valid', () async {
      // Arrange
      final viewModel = _Rig().viewModel();
      await viewModel.login(const LoginForm(email: 'nope', password: ''));

      // Act
      await viewModel.login(
        const LoginForm(email: 'ana@example.com', password: 'secret'),
      );

      // Assert
      expect(viewModel.state.formErrors.hasErrors, isFalse);
    });

    test('should_answer_server_error_and_stay_signed_out_when_credentials_are_wrong', () async {
      // Arrange
      const wrong = AppError('invalid-credentials', 'Wrong.');
      final viewModel = _Rig(login: _fails(wrong)).viewModel();

      // Act
      final result = await viewModel.login(
        const LoginForm(email: 'ana@example.com', password: 'secret'),
      );

      // Assert
      expect(errorOf(result), wrong);
      expect(viewModel.state.signedIn, isFalse);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_stay_signed_in_when_sync_fails', () async {
      // Arrange
      final rig = _Rig(sync: _fails(AdapterErrors.networkUnavailable));
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.login(
        const LoginForm(email: 'ana@example.com', password: 'secret'),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(viewModel.state.signedIn, isTrue);
    });

    test('should_answer_busy_when_a_request_is_in_flight', () async {
      // Arrange
      final gate = GatedCommand<Login, void>();
      final viewModel = LoginViewModel(
        login: gate,
        register: _ok(),
        syncProgress: _ok(),
      );
      const form = LoginForm(email: 'ana@example.com', password: 'secret');
      final inFlight = viewModel.login(form);

      // Act
      final second = await viewModel.login(form);
      gate.release(const Success(null));
      await inFlight;

      // Assert
      expect(errorOf(second), PresentationErrors.busy);
      expect(gate.calls, 1);
      expect(viewModel.state.busy, isFalse);
    });

    test('should_free_busy_and_rethrow_when_use_case_throws', () async {
      // Arrange
      final viewModel = LoginViewModel(
        login: ScriptedCommand<Login, void>.throwing(StateError('boom')),
        register: _ok(),
        syncProgress: _ok(),
      );

      // Act
      final login = viewModel.login(
        const LoginForm(email: 'ana@example.com', password: 'secret'),
      );

      // Assert
      await expectLater(login, throwsStateError);
      expect(viewModel.state.busy, isFalse);
    });
  });
}
