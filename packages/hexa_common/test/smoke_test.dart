import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

void main() {
  test('should_expose_the_error_when_result_is_a_failure', () {
    // Arrange
    const Result<int, String> result = Failure('not-found');

    // Act
    final text = switch (result) {
      Success(:final value) => 'value $value',
      Failure(:final error) => 'error $error',
    };

    // Assert
    expect(result.isSuccess, isFalse);
    expect(text, 'error not-found');
  });
}
