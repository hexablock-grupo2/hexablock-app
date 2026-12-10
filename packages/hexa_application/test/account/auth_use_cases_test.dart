import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const wrongCredentials = AppError('invalid-credentials', 'Wrong password.');
  const emailTaken = AppError('email-taken', 'Email already used.');

  late StubAuthGateway gateway;
  late InMemoryAuthTokenRepository tokens;

  setUp(() {
    gateway = StubAuthGateway();
    tokens = InMemoryAuthTokenRepository();
  });

  group('LoginUseCase', () {
    test('should_store_tokens_only_when_login_succeeds', () async {
      // Arrange
      final login = LoginUseCase(gateway, tokens);

      // Act
      final result = await login.execute(
        const Login(email: 'ana@example.com', password: 'secret-pass'),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(tokens.stored.isPresent, isTrue);
      expect(await tokens.isAuthenticated(), isTrue);
    });

    test('should_not_store_tokens_when_login_fails', () async {
      // Arrange
      gateway.loginFailure = wrongCredentials;
      final login = LoginUseCase(gateway, tokens);

      // Act
      final result = await login.execute(
        const Login(email: 'ana@example.com', password: 'nope'),
      );

      // Assert
      expect(errorOf(result), wrongCredentials);
      expect(await tokens.isAuthenticated(), isFalse);
    });

    test(
      'should_fail_with_storage_unavailable_when_tokens_cannot_be_saved',
      () async {
        // Arrange
        tokens.storeFailure = const AppError.storageUnavailable();
        final login = LoginUseCase(gateway, tokens);

        // Act
        final result = await login.execute(
          const Login(email: 'ana@example.com', password: 'secret-pass'),
        );

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
        expect(await tokens.isAuthenticated(), isFalse);
      },
    );

    test('should_keep_the_previous_tokens_when_a_second_login_fails', () async {
      // Arrange
      final login = LoginUseCase(gateway, tokens);
      expect(
        (await login.execute(
          const Login(email: 'ana@example.com', password: 'secret-pass'),
        )).isSuccess,
        isTrue,
      );
      gateway.loginFailure = wrongCredentials;

      // Act
      final result = await login.execute(
        const Login(email: 'ana@example.com', password: 'nope'),
      );

      // Assert
      expect(result.isSuccess, isFalse);
      expect(await tokens.isAuthenticated(), isTrue);
    });
  });

  group('RegisterUserUseCase', () {
    test('should_register_the_account_when_data_is_accepted', () async {
      // Arrange
      final register = RegisterUserUseCase(gateway);

      // Act
      final result = await register.execute(
        const RegisterUser(
          email: 'ana@example.com',
          username: 'ana',
          password: 'secret-pass',
        ),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(gateway.registered, ['ana@example.com']);
    });

    test('should_fail_with_gateway_error_when_email_is_taken', () async {
      // Arrange
      gateway.registerFailure = emailTaken;
      final register = RegisterUserUseCase(gateway);

      // Act
      final result = await register.execute(
        const RegisterUser(
          email: 'ana@example.com',
          username: 'ana',
          password: 'secret-pass',
        ),
      );

      // Assert
      expect(errorOf(result), emailTaken);
      expect(gateway.registered, isEmpty);
    });

    test('should_not_log_in_when_account_is_registered', () async {
      // Arrange
      final register = RegisterUserUseCase(gateway);

      // Act
      final result = await register.execute(
        const RegisterUser(
          email: 'ana@example.com',
          username: 'ana',
          password: 'secret-pass',
        ),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(await tokens.isAuthenticated(), isFalse);
    });
  });
}
