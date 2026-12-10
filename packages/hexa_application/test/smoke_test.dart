import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  test('should_use_the_reason_code_when_the_game_rejects_a_request', () {
    // Arrange
    const reason = RejectionReason('game-paused');

    // Act
    final error = AppError.rejected(reason);

    // Assert
    expect(error.code, 'game-paused');
  });
}
