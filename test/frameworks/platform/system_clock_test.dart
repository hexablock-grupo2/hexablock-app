import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/platform/system_clock.dart';

void main() {
  group('SystemClock', () {
    test('should_tell_the_current_time_when_asked', () {
      // Arrange
      const clock = SystemClock();
      final before = DateTime.now();

      // Act
      final now = clock.now();

      // Assert
      final after = DateTime.now();
      expect(now.isBefore(before), isFalse);
      expect(now.isAfter(after), isFalse);
    });
  });
}
