import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_view_model.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/rendering/swipe_direction_mapper.dart';

void main() {
  test('should_return_same_hex_when_converting_its_centre_back', () {
    // Arrange
    const layout = HexLayout(size: 23, origin: Offset(100, 80));
    final coords = [
      for (var q = -3; q <= 3; q++)
        for (var r = -3; r <= 3; r++) (q, r),
    ];

    // Act
    final roundTrip = [
      for (final (q, r) in coords) layout.hexAt(layout.centerOf(q, r)),
    ];

    // Assert
    expect(roundTrip, coords);
  });

  test('should_pick_nearest_hex_when_point_is_near_a_corner', () {
    // Arrange
    const layout = HexLayout(size: 10);
    final insideEastHex = layout.centerOf(1, 0) - const Offset(6, 0);

    // Act
    final hex = layout.hexAt(insideEastHex);

    // Assert
    expect(hex, (1, 0));
  });

  test('should_map_screen_angles_to_the_six_directions', () {
    // Arrange
    final degrees = {
      0: SwipeDirection.east,
      60: SwipeDirection.southEast,
      120: SwipeDirection.southWest,
      180: SwipeDirection.west,
      -120: SwipeDirection.northWest,
      -60: SwipeDirection.northEast,
      -170: SwipeDirection.west,
      20: SwipeDirection.east,
    };

    // Act
    final mapped = {
      for (final entry in degrees.entries)
        entry.key: swipeDirectionFromAngle(entry.key * math.pi / 180),
    };

    // Assert
    expect(mapped, degrees);
  });
}
