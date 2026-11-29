import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/auth/auth_gateway.dart';
import 'package:hexablock_app/adapters/presentation/auth/auth_validation.dart';
import 'package:hexablock_app/adapters/presentation/auth/login_view_model.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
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

AppError _error(Result<void, AppError> result) =>
    (result as Failure<void, AppError>).error;

void main() {
  test('should_not_call_gateway_when_form_is_invalid', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = LoginViewModel(gateway: gateway);

    // Act
    final result = await viewModel.login(
      const LoginForm(email: 'ana', password: '123'),
    );

    // Assert
    final error = _error(result) as InvalidFormError;
    expect(gateway.calls, 0);
    expect(error.email, FieldError.invalidEmail);
    expect(error.password, FieldError.passwordTooShort);
  });

  test('should_sign_in_when_credentials_are_accepted', () async {
    // Arrange
    final viewModel = LoginViewModel(gateway: const FakeAuthGateway());

    // Act
    final result = await viewModel.login(
      const LoginForm(email: 'ana@hexablock.dev', password: 'secret-123'),
    );

    // Assert
    expect(result.isSuccess(), isTrue);
    expect(viewModel.signedInUser, 'ana');
  });

  test('should_fail_with_invalid_credentials_when_password_is_wrong', () async {
    // Arrange
    final viewModel = LoginViewModel(gateway: const FakeAuthGateway());

    // Act
    final result = await viewModel.login(
      const LoginForm(
        email: 'ana@hexablock.dev',
        password: FakeAuthGateway.wrongPassword,
      ),
    );

    // Assert
    expect(_error(result).code, AuthErrorCodes.invalidCredentials);
    expect(viewModel.signedInUser, isNull);
  });

  test('should_require_valid_username_when_registering', () async {
    // Arrange
    final gateway = _SpyGateway();
    final viewModel = LoginViewModel(gateway: gateway);

    // Act
    final result = await viewModel.register(
      const RegisterForm(
        email: 'ana@hexablock.dev',
        username: 'a!',
        password: 'secret-123',
      ),
    );

    // Assert
    expect(
      (_error(result) as InvalidFormError).username,
      FieldError.usernameLength,
    );
    expect(gateway.calls, 0);
  });

  test(
    'should_fail_with_email_taken_when_registering_an_existing_email',
    () async {
      // Arrange
      final viewModel = LoginViewModel(gateway: const FakeAuthGateway());

      // Act
      final result = await viewModel.register(
        const RegisterForm(
          email: FakeAuthGateway.takenEmail,
          username: 'ana_p',
          password: 'secret-123',
        ),
      );

      // Assert
      expect(_error(result).code, AuthErrorCodes.emailTaken);
    },
  );

  test('should_register_and_keep_username_when_form_is_valid', () async {
    // Arrange
    final viewModel = LoginViewModel(gateway: const FakeAuthGateway());

    // Act
    final result = await viewModel.register(
      const RegisterForm(
        email: 'ana@hexablock.dev',
        username: 'ana_p',
        password: 'secret-123',
      ),
    );

    // Assert
    expect(result.isSuccess(), isTrue);
    expect(viewModel.signedInUser, 'ana_p');
  });
}
