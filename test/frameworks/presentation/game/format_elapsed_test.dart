import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_hud.dart';

void main() {
  test('should_pad_the_seconds_when_less_than_ten', () {
    // Arrange
    const elapsed = Duration(minutes: 3, seconds: 7);

    // Act
    final text = formatElapsed(elapsed);

    // Assert
    expect(text, '3:07');
  });

  test('should_count_minutes_past_an_hour_when_the_game_is_long', () {
    // Arrange
    const elapsed = Duration(hours: 1, minutes: 5, seconds: 9);

    // Act
    final text = formatElapsed(elapsed);

    // Assert
    expect(text, '65:09');
  });

  test('should_show_zero_when_the_duration_is_negative', () {
    // Arrange
    const elapsed = Duration(seconds: -5);

    // Act
    final text = formatElapsed(elapsed);

    // Assert
    expect(text, '0:00');
  });
}
