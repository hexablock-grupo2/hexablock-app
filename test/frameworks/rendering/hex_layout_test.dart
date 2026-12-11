import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';

import '../../support/hexa_fit_15_figure.dart';

void main() {
  final sqrt3 = math.sqrt(3);

  test('should_place_hex_at_origin_when_coordinates_are_zero', () {
    // Arrange
    const layout = HexLayout(size: 10, origin: Offset(5, 7));

    // Act
    final center = layout.centerOf(0, 0);

    // Assert
    expect(center, const Offset(5, 7));
  });

  test('should_move_right_by_sqrt3_size_when_stepping_east', () {
    // Arrange
    const layout = HexLayout(size: 10);

    // Act
    final center = layout.centerOf(1, 0);

    // Assert
    expect(center.dx, closeTo(sqrt3 * 10, 1e-9));
    expect(center.dy, closeTo(0, 1e-9));
  });

  test('should_shift_half_a_hex_right_when_moving_one_row_down', () {
    // Arrange
    const layout = HexLayout(size: 10);

    // Act
    final center = layout.centerOf(0, 1);

    // Assert
    expect(center.dx, closeTo(sqrt3 / 2 * 10, 1e-9));
    expect(center.dy, closeTo(15, 1e-9));
  });

  test('should_be_halfway_when_the_point_is_between_two_hexes', () {
    // Arrange
    const layout = HexLayout(size: 10, origin: Offset(5, 7));
    final middle = (layout.centerOf(1, -1) + layout.centerOf(2, 1)) / 2;

    // Act
    final point = layout.pointAt(1.5, 0);

    // Assert
    expect(point.dx, closeTo(middle.dx, 1e-9));
    expect(point.dy, closeTo(middle.dy, 1e-9));
  });

  test('should_have_a_corner_straight_up_when_hexes_are_pointy_top', () {
    // Arrange
    const layout = HexLayout(size: 10);

    // Act
    final corners = layout.cornersOf(0, 0);

    // Assert
    expect(corners, hasLength(6));
    expect(
      corners.any((c) => c.dx.abs() < 1e-9 && (c.dy + 10).abs() < 1e-9),
      isTrue,
    );
  });

  test('should_keep_every_corner_inside_the_box_when_layout_is_fitted', () {
    // Arrange
    final cells = [
      for (var q = -2; q <= 2; q++)
        for (var r = -2; r <= 2; r++)
          if ((q + r).abs() <= 2) (q, r),
    ];
    const box = Size(200, 120);

    // Act
    final layout = HexLayout.fitting(cells, box);

    // Assert
    final corners = [for (final (q, r) in cells) ...layout.cornersOf(q, r)];
    for (final corner in corners) {
      expect(corner.dx, inInclusiveRange(-1e-6, box.width + 1e-6));
      expect(corner.dy, inInclusiveRange(-1e-6, box.height + 1e-6));
    }
  });

  test(
    'should_keep_every_corner_inside_the_box_when_figure_is_hexa_fit_15',
    () {
      // Arrange
      const box = Size(328, 380);

      // Act
      final layout = HexLayout.fitting(hexaFit15Figure, box);

      // Assert
      final corners = [
        for (final (q, r) in hexaFit15Figure) ...layout.cornersOf(q, r),
      ];
      for (final corner in corners) {
        expect(corner.dx, inInclusiveRange(-1e-6, box.width + 1e-6));
        expect(corner.dy, inInclusiveRange(-1e-6, box.height + 1e-6));
      }
    },
  );

  test('should_keep_room_above_the_top_row_when_extra_top_is_given', () {
    // Arrange
    const cells = [(0, 0), (1, 0), (0, 1)];
    const box = Size(200, 200);

    // Act
    final plain = HexLayout.fitting(cells, box);
    final roomy = HexLayout.fitting(cells, box, extraTop: 0.7);

    // Assert
    final topOfRow = roomy.cornersOf(0, 0).map((c) => c.dy).reduce(math.min);
    expect(roomy.size, lessThan(plain.size));
    expect(topOfRow - 0.7 * roomy.size, greaterThanOrEqualTo(-1e-6));
  });

  test('should_return_zero_size_when_there_are_no_cells', () {
    // Arrange
    const box = Size(100, 100);

    // Act
    final layout = HexLayout.fitting(const [], box);

    // Assert
    expect(layout.size, 0);
  });

  test('should_return_zero_size_when_the_box_is_empty', () {
    // Arrange
    const cells = [(0, 0)];

    // Act
    final layout = HexLayout.fitting(cells, Size.zero);

    // Assert
    expect(layout.size, 0);
  });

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

  test('should_answer_origin_when_layout_has_no_size', () {
    // Arrange
    const layout = HexLayout(size: 0);

    // Act
    final hex = layout.hexAt(const Offset(40, 40));

    // Assert
    expect(hex, (0, 0));
  });
}
