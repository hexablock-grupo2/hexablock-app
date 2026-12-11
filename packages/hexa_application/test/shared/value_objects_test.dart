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

    test('should_be_a_refusal_when_the_game_said_no', () {
      // Arrange
      const reason = RejectionReason('cell-taken');

      // Act
      final refusal = AppError.rejected(reason);
      const broken = AppError.storageUnavailable();

      // Assert
      expect(refusal.isRefusal, isTrue);
      expect(broken.isRefusal, isFalse);
    });

    test('should_be_equal_when_only_the_refusal_differs', () {
      // Arrange
      final refusal = AppError.rejected(const RejectionReason('cell-taken'));

      // Act
      final copy = AppError(refusal.code, refusal.message);

      // Assert
      expect(copy, refusal);
      expect(copy.hashCode, refusal.hashCode);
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
