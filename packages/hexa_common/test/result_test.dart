import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

void main() {
  group('Result', () {
    test('should_be_success_when_built_with_a_value', () {
      // Arrange
      const Result<int, String> result = Success(5);

      // Act
      final success = result.isSuccess;

      // Assert
      expect(success, isTrue);
    });

    test('should_be_failure_when_built_with_an_error', () {
      // Arrange
      const Result<int, String> result = Failure('boom');

      // Act
      final success = result.isSuccess;

      // Assert
      expect(success, isFalse);
    });

    test('should_expose_value_when_result_is_success', () {
      // Arrange
      const Result<int, String> result = Success(5);

      // Act
      final text = switch (result) {
        Success(:final value) => 'ok $value',
        Failure(:final error) => 'error $error',
      };

      // Assert
      expect(text, 'ok 5');
    });

    test('should_expose_error_when_result_is_failure', () {
      // Arrange
      const Result<int, String> result = Failure('boom');

      // Act
      final text = switch (result) {
        Success(:final value) => 'ok $value',
        Failure(:final error) => 'error $error',
      };

      // Assert
      expect(text, 'error boom');
    });

    test(
      'should_support_a_result_with_nothing_to_return_when_value_is_void',
      () {
        // Arrange
        const Result<void, String> result = Success(null);

        // Act
        final success = result.isSuccess;

        // Assert
        expect(success, isTrue);
      },
    );

    test('should_be_equal_when_both_successes_hold_equal_values', () {
      // Arrange
      const Result<int, String> first = Success(1);
      const Result<int, String> second = Success(1);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_successes_hold_different_values', () {
      // Arrange
      const Result<int, String> first = Success(1);
      const Result<int, String> second = Success(2);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isFalse);
    });

    test('should_be_equal_when_both_failures_hold_equal_errors', () {
      // Arrange
      const Result<int, String> first = Failure('boom');
      const Result<int, String> second = Failure('boom');

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_failures_hold_different_errors', () {
      // Arrange
      const Result<int, String> first = Failure('boom');
      const Result<int, String> second = Failure('bang');

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isFalse);
    });

    test('should_not_be_equal_when_one_is_success_and_the_other_failure', () {
      // Arrange
      const Result<String, String> success = Success('same');
      const Result<String, String> failure = Failure('same');

      // Act
      final successEqualsFailure = success == failure;
      final failureEqualsSuccess = failure == success;

      // Assert
      expect(successEqualsFailure, isFalse);
      expect(failureEqualsSuccess, isFalse);
    });

    test('should_describe_itself_when_converted_to_text', () {
      // Arrange
      const Result<int, String> success = Success(5);
      const Result<int, String> failure = Failure('boom');

      // Act
      final successText = success.toString();
      final failureText = failure.toString();

      // Assert
      expect(successText, 'Success(5)');
      expect(failureText, 'Failure(boom)');
    });
  });
}
