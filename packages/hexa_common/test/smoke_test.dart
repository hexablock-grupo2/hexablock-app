import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

void main() {
  test('should_expose_the_error_when_result_is_a_failure', () {
    // Arrange
    const result = Failure<int, String>('not-found');

    // Act
    final error = result.error;

    // Assert
    expect(result.isSuccess, isFalse);
    expect(error, 'not-found');
  });
}
