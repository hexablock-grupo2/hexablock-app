import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/auth/auth_validation.dart';
import 'package:hexablock_app/adapters/presentation/auth/auth_view_model.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_auth_gateway.dart';

/// Counts calls and delegates to the fake gateway.
class _SpyGateway implements IAuthGateway {
  int calls = 0;

  @override
  Future<AuthOutcome> login(String email, String password) {
    calls++;
    return const FakeAuthGateway().login(email, password);
  }

  @override
  Future<AuthOutcome> register(String email, String username, String password) {
    calls++;
    return const FakeAuthGateway().register(email, username, password);
  }
}

void main() {
  test('should_not_call_gateway_when_form_is_invalid', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = AuthViewModel(gateway: gateway);

    // Act
    await viewModel.submit(email: 'ana', password: '123');

    // Assert
    expect(gateway.calls, 0);
    expect(viewModel.errors.email, FieldError.invalidEmail);
    expect(viewModel.errors.password, FieldError.passwordTooShort);
  });

  test('should_sign_in_when_credentials_are_accepted', () async {
    // Arrange
    final viewModel = AuthViewModel(gateway: const FakeAuthGateway());

    // Act
    await viewModel.submit(email: 'ana@hexablock.dev', password: 'secret-123');

    // Assert
    expect(viewModel.signedInUser, 'ana');
    expect(viewModel.failure, isNull);
    expect(viewModel.submitting, isFalse);
  });

  test('should_report_invalid_credentials_when_password_is_wrong', () async {
    // Arrange
    final viewModel = AuthViewModel(gateway: const FakeAuthGateway());

    // Act
    await viewModel.submit(
      email: 'ana@hexablock.dev',
      password: FakeAuthGateway.wrongPassword,
    );

    // Assert
    expect(viewModel.failure, AuthFailure.invalidCredentials);
    expect(viewModel.signedInUser, isNull);
  });

  test('should_require_valid_username_when_registering', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = AuthViewModel(gateway: gateway)
      ..setMode(AuthMode.register);

    // Act
    await viewModel.submit(
      email: 'ana@hexablock.dev',
      username: 'a!',
      password: 'secret-123',
    );

    // Assert
    expect(viewModel.errors.username, FieldError.usernameLength);
    expect(gateway.calls, 0);
  });

  test(
    'should_report_email_taken_when_registering_an_existing_email',
    () async {
      // Arrange
      final viewModel = AuthViewModel(gateway: const FakeAuthGateway())
        ..setMode(AuthMode.register);

      // Act
      await viewModel.submit(
        email: FakeAuthGateway.takenEmail,
        username: 'ana_p',
        password: 'secret-123',
      );

      // Assert
      expect(viewModel.failure, AuthFailure.emailTaken);
    },
  );

  test('should_clear_errors_when_mode_changes', () async {
    // Arrange
    final viewModel = AuthViewModel(gateway: const FakeAuthGateway());
    await viewModel.submit(email: '', password: '');

    // Act
    viewModel.setMode(AuthMode.register);

    // Assert
    expect(viewModel.errors.isEmpty, isTrue);
    expect(viewModel.mode, AuthMode.register);
  });
}
