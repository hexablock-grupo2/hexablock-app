import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/merge/merge_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/merge/merge_gesture_mapper.dart';
import 'package:hexa_adapters/src/variants/merge/merge_panel_mapper.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/variant_fixtures.dart';

const double _degree = 3.141592653589793 / 180;

void main() {
  final state = mergeFixture().stateAfter(7, 0);

  group('MergeCellViewMapper', () {
    test('should_draw_number_and_tile_colour_when_cell_holds_a_tile', () {
      // Arrange
      const mapper = MergeCellViewMapper();

      // Act
      final view = mapper.toCellView(HexCoord.origin, NumberTile(64));

      // Assert
      expect(
        view,
        const CellView(
          q: 0,
          r: 0,
          color: Optional.of('tile-64'),
          label: Optional.of('64'),
        ),
      );
    });
  });

  group('MergeGestureMapper', () {
    const mapper = MergeGestureMapper();

    Optional<Slide> swipe(double degrees) =>
        mapper.toMove(Swipe(degrees * _degree), state);

    test('should_map_swipe_of_60_degrees_to_south_east_when_merge', () {
      // Arrange
      const angle = 60 * _degree;

      // Act
      final move = mapper.toMove(const Swipe(angle), state);

      // Assert
      expect(move, const Optional.of(Slide(HexDirection.southEast)));
    });

    test('should_map_each_axis_angle_to_its_direction_when_merge', () {
      // Arrange
      const expected = [
        (0.0, HexDirection.east),
        (60.0, HexDirection.southEast),
        (120.0, HexDirection.southWest),
        (180.0, HexDirection.west),
        (240.0, HexDirection.northWest),
        (300.0, HexDirection.northEast),
      ];

      // Act
      final moves = [for (final (degrees, _) in expected) swipe(degrees)];

      // Assert
      expect(moves, [
        for (final (_, direction) in expected) Optional.of(Slide(direction)),
      ]);
    });

    test('should_pick_the_nearest_direction_when_angle_is_between_axes', () {
      // Arrange
      const nearEast = 29.0;
      const nearSouthEast = 31.0;

      // Act
      final east = swipe(nearEast);
      final southEast = swipe(nearSouthEast);

      // Assert
      expect(east, const Optional.of(Slide(HexDirection.east)));
      expect(southEast, const Optional.of(Slide(HexDirection.southEast)));
    });

    test('should_wrap_the_angle_when_it_is_negative_or_over_a_full_turn', () {
      // Arrange
      const negative = -60.0;
      const overOneTurn = 420.0;

      // Act
      final northEast = swipe(negative);
      final southEast = swipe(overOneTurn);

      // Assert
      expect(northEast, const Optional.of(Slide(HexDirection.northEast)));
      expect(southEast, const Optional.of(Slide(HexDirection.southEast)));
    });

    test('should_ignore_swipe_when_angle_is_not_a_number', () {
      // Arrange
      const gesture = Swipe(double.nan);

      // Act
      final move = mapper.toMove(gesture, state);

      // Assert
      expect(move, const Optional<Slide>.empty());
    });

    test('should_ignore_gesture_when_it_is_not_a_swipe', () {
      // Arrange
      final gestures = <BoardGesture>[
        const TapCell(0, 0),
        const PlaceTrayItem(0, 0, 0),
        const RotateTrayItem(0, clockwise: false),
      ];

      // Act
      final moves = gestures.map((gesture) => mapper.toMove(gesture, state));

      // Assert
      expect(moves, everyElement(const Optional<Slide>.empty()));
    });
  });

  group('MergePanelMapper', () {
    test('should_show_no_tray_and_no_values_when_game_is_merge', () {
      // Arrange
      const mapper = MergePanelMapper();

      // Act
      final panel = mapper.toPanel(state, const Optional.of(0));

      // Assert
      expect(panel, PanelView.empty);
    });
  });
}
