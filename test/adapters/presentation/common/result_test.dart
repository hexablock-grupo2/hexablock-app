import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';

void main() {
  test('should_report_success_when_result_holds_a_value', () {
    // Arrange
    const Result<int, AppError> result = Success(42);

    // Act
    final success = result.isSuccess();

    // Assert
    expect(success, isTrue);
    expect((result as Success<int, AppError>).value, 42);
  });

  test('should_report_failure_when_result_holds_an_error', () {
    // Arrange
    const Result<int, AppError> result = Failure(AppError('offline', 'x'));

    // Act
    final success = result.isSuccess();

    // Assert
    expect(success, isFalse);
    expect((result as Failure<int, AppError>).error.code, 'offline');
  });
}
