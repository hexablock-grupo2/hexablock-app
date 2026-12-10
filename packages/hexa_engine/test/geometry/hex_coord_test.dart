import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('HexCoord', () {
    test('should_sum_cube_coordinates_to_zero_when_s_is_derived', () {
      // Arrange
      const coords = [
        HexCoord(0, 0),
        HexCoord(2, -5),
        HexCoord(-3, 1),
        HexCoord(4, 4),
      ];

      // Act
      final sums = [for (final c in coords) c.q + c.r + c.s];

      // Assert
      expect(sums, everyElement(0));
      expect(const HexCoord(2, -5).s, 3);
    });

    test('should_return_six_distinct_neighbours_when_asked_for_neighbours', () {
      // Arrange
      const center = HexCoord(1, -2);

      // Act
      final neighbours = {
        for (final direction in HexDirection.values) center.neighbor(direction),
      };

      // Assert
      expect(neighbours, hasLength(6));
      expect(neighbours.every((n) => n.distanceTo(center) == 1), isTrue);
    });

    test('should_step_to_the_expected_cell_when_moving_in_each_direction', () {
      // Arrange
      const origin = HexCoord.origin;

      // Act
      final steps = {
        for (final direction in HexDirection.values)
          direction: origin.neighbor(direction),
      };

      // Assert
      expect(steps, {
        HexDirection.east: const HexCoord(1, 0),
        HexDirection.southEast: const HexCoord(0, 1),
        HexDirection.southWest: const HexCoord(-1, 1),
        HexDirection.west: const HexCoord(-1, 0),
        HexDirection.northWest: const HexCoord(0, -1),
        HexDirection.northEast: const HexCoord(1, -1),
      });
    });

    test(
      'should_return_to_the_start_when_stepping_to_the_opposite_direction',
      () {
        // Arrange
        const start = HexCoord(2, -1);

        for (final direction in HexDirection.values) {
          // Act
          final back = start.neighbor(direction).neighbor(direction.opposite);

          // Assert
          expect(back, start, reason: '$direction');
        }
      },
    );

    test('should_pair_each_direction_with_the_one_pointing_the_other_way', () {
      // Arrange
      final expected = {
        HexDirection.east: HexDirection.west,
        HexDirection.southEast: HexDirection.northWest,
        HexDirection.southWest: HexDirection.northEast,
      };

      for (final MapEntry(key: direction, value: opposite)
          in expected.entries) {
        // Act
        final first = direction.opposite;
        final second = opposite.opposite;

        // Assert
        expect(first, opposite);
        expect(second, direction);
      }
    });

    test('should_be_equal_when_q_and_r_match', () {
      // Arrange
      const first = HexCoord(3, -1);
      const second = HexCoord(3, -1);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_q_or_r_differ', () {
      // Arrange
      const base = HexCoord(3, -1);

      // Act
      final sameQ = base == const HexCoord(3, 0);
      final sameR = base == const HexCoord(2, -1);

      // Assert
      expect(sameQ, isFalse);
      expect(sameR, isFalse);
    });

    test('should_describe_itself_when_converted_to_text', () {
      // Arrange
      const coord = HexCoord(3, -1);

      // Act
      final text = coord.toString();

      // Assert
      expect(text, 'HexCoord(3, -1)');
    });

    test('should_compute_distance_when_coords_differ', () {
      // Arrange
      const origin = HexCoord.origin;

      // Act
      final distances = [
        origin.distanceTo(const HexCoord(1, 1)),
        origin.distanceTo(const HexCoord(3, -3)),
        origin.distanceTo(const HexCoord(-2, 0)),
        const HexCoord(2, -1).distanceTo(const HexCoord(-1, 2)),
      ];

      // Assert
      expect(distances, [2, 3, 2, 3]);
    });

    test('should_be_zero_when_distance_is_to_the_same_coord', () {
      // Arrange
      const coord = HexCoord(-2, 3);

      // Act
      final distance = coord.distanceTo(coord);

      // Assert
      expect(distance, 0);
    });

    test('should_be_symmetric_when_distance_is_computed_both_ways', () {
      // Arrange
      const a = HexCoord(-3, 2);
      const b = HexCoord(4, -1);

      // Act
      final forward = a.distanceTo(b);
      final backward = b.distanceTo(a);

      // Assert
      expect(forward, backward);
    });

    test(
      'should_turn_clockwise_through_the_directions_when_rotated_by_one',
      () {
        // Arrange
        const origin = HexCoord.origin;

        for (final direction in HexDirection.values) {
          // Act
          final rotated = origin.neighbor(direction).rotated60(origin, 1);

          // Assert
          final next = HexDirection
              .values[(direction.index + 1) % HexDirection.values.length];
          expect(rotated, origin.neighbor(next), reason: '$direction');
        }
      },
    );

    test('should_turn_counterclockwise_when_steps_are_negative', () {
      // Arrange
      const coord = HexCoord(1, 0);

      // Act
      final rotated = coord.rotated60(HexCoord.origin, -1);

      // Assert
      expect(rotated, const HexCoord(1, -1));
    });

    test('should_return_same_coord_when_rotated_six_times', () {
      // Arrange
      const coord = HexCoord(3, -1);
      const center = HexCoord(1, 1);

      // Act
      final rotated = coord.rotated60(center, 6);

      // Assert
      expect(rotated, coord);
    });

    test('should_mirror_through_the_center_when_rotated_three_times', () {
      // Arrange
      const coord = HexCoord(3, -1);

      // Act
      final rotated = coord.rotated60(HexCoord.origin, 3);

      // Assert
      expect(rotated, const HexCoord(-3, 1));
    });

    test('should_rotate_like_a_remainder_when_steps_exceed_six', () {
      // Arrange
      const coord = HexCoord(2, -1);

      // Act
      final seven = coord.rotated60(HexCoord.origin, 7);
      final one = coord.rotated60(HexCoord.origin, 1);
      final minusFive = coord.rotated60(HexCoord.origin, -5);

      // Assert
      expect(seven, one);
      expect(minusFive, one);
    });

    test('should_keep_distance_to_center_when_rotated', () {
      // Arrange
      const coord = HexCoord(3, -2);
      const center = HexCoord(1, 1);

      for (var steps = -6; steps <= 6; steps++) {
        // Act
        final rotated = coord.rotated60(center, steps);

        // Assert
        expect(
          rotated.distanceTo(center),
          coord.distanceTo(center),
          reason: 'steps $steps',
        );
      }
    });

    test('should_rotate_around_the_center_when_center_is_not_the_origin', () {
      // Arrange
      const center = HexCoord(2, 2);
      const coord = HexCoord(3, 2);

      // Act
      final rotated = coord.rotated60(center, 1);

      // Assert
      expect(rotated, const HexCoord(2, 3));
    });

    test('should_stay_in_place_when_rotated_around_itself', () {
      // Arrange
      const coord = HexCoord(2, -3);

      // Act
      final rotated = coord.rotated60(coord, 2);

      // Assert
      expect(rotated, coord);
    });
  });
}
