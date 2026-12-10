import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/swipe_angle.dart';

double _degrees(double radians) => radians * 180 / math.pi;

void main() {
  test('should_give_zero_degrees_when_swiping_east', () {
    // Arrange
    const velocity = Offset(500, 0);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(_degrees(angle), closeTo(0, 1e-9));
  });

  test('should_give_sixty_degrees_when_swiping_south_east', () {
    // Arrange
    final velocity = Offset.fromDirection(math.pi / 3, 500);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(_degrees(angle), closeTo(60, 1e-9));
  });

  test('should_give_one_hundred_eighty_degrees_when_swiping_west', () {
    // Arrange
    const velocity = Offset(-500, 0);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(_degrees(angle), closeTo(180, 1e-9));
  });

  test('should_give_two_hundred_forty_degrees_when_swiping_north_west', () {
    // Arrange
    final velocity = Offset.fromDirection(-2 * math.pi / 3, 500);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(_degrees(angle), closeTo(240, 1e-9));
  });

  test('should_give_three_hundred_degrees_when_swiping_north_east', () {
    // Arrange
    final velocity = Offset.fromDirection(-math.pi / 3, 500);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(_degrees(angle), closeTo(300, 1e-9));
  });

  test('should_stay_below_a_full_turn_when_swiping_just_above_east', () {
    // Arrange
    const velocity = Offset(500, -1);

    // Act
    final angle = swipeAngleOf(velocity);

    // Assert
    expect(angle, lessThan(2 * math.pi));
    expect(angle, greaterThan(0));
  });
}
