import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('AppError', () {
    test('should_use_the_rejection_code_when_built_from_a_rejection', () {
      // Arrange
      const reason = RejectionReason('cell-taken');

      // Act
      final error = AppError.rejected(reason);

      // Assert
      expect(error.code, 'cell-taken');
    });
  });

  group('AuthTokens', () {
    test('should_not_show_the_tokens_when_written_as_text', () {
      // Arrange
      const tokens = AuthTokens(
        accessToken: 'secret-access',
        refreshToken: 'secret-refresh',
      );

      // Act
      final text = tokens.toString();

      // Assert
      expect(text, isNot(contains('secret')));
    });
  });
}
