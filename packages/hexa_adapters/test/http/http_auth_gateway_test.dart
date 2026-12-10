import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../support/api_rig.dart';
import '../support/expect_unreadable.dart';

void main() {
  group('HttpAuthGateway login', () {
    test('should_answer_tokens_when_login_200', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, {
          'accessToken': 'access-9',
          'refreshToken': 'refresh-9',
        }),
      );
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'correct-horse');

      // Assert
      expect(
        valueOf(result),
        const AuthTokens(accessToken: 'access-9', refreshToken: 'refresh-9'),
      );
    });

    test('should_post_email_and_password_without_token_when_login', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, {
          'accessToken': 'access-9',
          'refreshToken': 'refresh-9',
        }),
      );
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'correct-horse');

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.method, 'POST');
      expect(rig.sent.single.url.path, '/auth/login');
      expect(bodyOf(rig.sent.single), {
        'email': 'ana@example.com',
        'password': 'correct-horse',
      });
      expect(rig.sent.single.headers.containsKey('authorization'), isFalse);
    });

    test('should_answer_server_code_when_credentials_are_wrong', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => errorResponse(401, 'invalid-credentials'),
      );
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'wrong-password');

      // Assert
      expect(errorOf(result).code, 'invalid-credentials');
      expect(rig.sent, hasLength(1));
    });

    test('should_answer_invalid_response_when_login_has_no_tokens', () async {
      // Arrange
      final rig = ApiRig((_) async => jsonResponse(200, {'accessToken': 'a'}));
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'correct-horse');

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test('should_answer_invalid_response_when_login_body_is_empty', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(200));
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'correct-horse');

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test('should_answer_network_unavailable_when_no_connection', () async {
      // Arrange
      final rig = ApiRig((_) async => throw const FormatException('down'));
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.login('ana@example.com', 'correct-horse');

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
    });
  });

  group('HttpAuthGateway register', () {
    test('should_succeed_when_register_answers_201_without_body', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(201));
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.register(
        'ana@example.com',
        'ana_01',
        'correct-horse',
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.method, 'POST');
      expect(rig.sent.single.url.path, '/auth/register');
      expect(bodyOf(rig.sent.single), {
        'email': 'ana@example.com',
        'username': 'ana_01',
        'password': 'correct-horse',
      });
    });

    test('should_answer_server_code_when_email_is_taken', () async {
      // Arrange
      final rig = ApiRig((_) async => errorResponse(409, 'email-taken'));
      final gateway = HttpAuthGateway(rig.api);

      // Act
      final result = await gateway.register(
        'ana@example.com',
        'ana_01',
        'correct-horse',
      );

      // Assert
      expect(errorOf(result).code, 'email-taken');
    });

    test(
      'should_not_put_the_password_in_the_error_when_register_fails',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => errorResponse(400, 'validation-failed'),
        );
        final gateway = HttpAuthGateway(rig.api);

        // Act
        final result = await gateway.register(
          'ana@example.com',
          'a',
          'secret-pw',
        );

        // Assert
        expect(errorOf(result).toString(), isNot(contains('secret-pw')));
      },
    );
  });
}
