import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/sort/sort_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/sort/sort_gesture_mapper.dart';
import 'package:hexa_adapters/src/variants/sort/sort_panel_mapper.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/variant_fixtures.dart';

void main() {
  final state = SortState(
    HexBoard<ColorStack>.empty(HexagonShape(1)),
    next: ColorStack(const [TileColor.red, TileColor.blue, TileColor.blue]),
    goalsDone: 2,
    goalsTarget: 5,
  );

  group('SortCellViewMapper', () {
    test('should_list_chips_bottom_first_when_sort_cell', () {
      // Arrange
      const mapper = SortCellViewMapper();
      final stack = ColorStack(const [TileColor.green, TileColor.orange]);

      // Act
      final view = mapper.toCellView(const HexCoord(0, 1), stack);

      // Assert
      expect(view.layers, ['green', 'orange']);
      expect(view.color, const Optional.of('orange'));
      expect((view.q, view.r), (0, 1));
    });

    test('should_say_cells_can_stack_when_the_variant_is_sort', () {
      // Arrange
      const mapper = SortCellViewMapper();
      const boardMapper = BoardViewMapper<ColorStack>(mapper);
      final empty = HexBoard<ColorStack>.empty(HexagonShape(1));

      // Act
      final board = boardMapper.map(empty);

      // Assert
      expect(board.cellsCanStack, isTrue);
    });
  });

  group('SortGestureMapper', () {
    const mapper = SortGestureMapper();
    final expected = const Optional.of(PlaceStack(HexCoord(1, -1)));

    test('should_place_stack_on_the_cell_when_cell_is_tapped', () {
      // Arrange
      const gesture = TapCell(1, -1);

      // Act
      final move = mapper.toMove(gesture, state);

      // Assert
      expect(move, expected);
    });

    test('should_place_stack_on_the_cell_when_the_stack_is_dropped', () {
      // Arrange
      const gesture = PlaceTrayItem(0, 1, -1);

      // Act
      final move = mapper.toMove(gesture, state);

      // Assert
      expect(move, expected);
    });

    test('should_ignore_gesture_when_tray_index_is_not_the_next_stack', () {
      // Arrange
      const gesture = PlaceTrayItem(1, 1, -1);

      // Act
      final move = mapper.toMove(gesture, state);

      // Assert
      expect(move, const Optional<PlaceStack>.empty());
    });

    test('should_ignore_gesture_when_it_is_a_swipe_or_a_rotation', () {
      // Arrange
      final gestures = <BoardGesture>[
        const Swipe(0),
        const RotateTrayItem(0, clockwise: true),
      ];

      // Act
      final moves = gestures.map((gesture) => mapper.toMove(gesture, state));

      // Assert
      expect(moves, everyElement(const Optional<PlaceStack>.empty()));
    });
  });

  group('SortPanelMapper', () {
    const mapper = SortPanelMapper();

    test('should_offer_next_stack_as_only_tray_item_when_panel_is_built', () {
      // Arrange
      const selected = Optional<int>.empty();

      // Act
      final panel = mapper.toPanel(state, selected);

      // Assert
      expect(panel.tray.key, 'tray.nextStack');
      expect(panel.tray.items, hasLength(1));
      final cell = panel.tray.items.single.shape.cells.single;
      expect((cell.q, cell.r), (0, 0));
      expect(cell.layers, ['red', 'blue', 'blue']);
      expect(panel.tray.items.single.selected, isFalse);
      expect(panel.tray.items.single.rotatable, isFalse);
    });

    test('should_say_the_next_stack_can_stack_when_panel_is_built', () {
      // Arrange
      const selected = Optional<int>.empty();

      // Act
      final panel = mapper.toPanel(state, selected);

      // Assert
      expect(panel.tray.items.single.shape.cellsCanStack, isTrue);
    });

    test('should_mark_next_stack_selected_when_tray_index_zero_is_picked', () {
      // Arrange
      const selected = Optional<int>.of(0);

      // Act
      final panel = mapper.toPanel(state, selected);

      // Assert
      expect(panel.tray.items.single.selected, isTrue);
    });

    test('should_show_goals_done_over_target_when_panel_is_built', () {
      // Arrange
      const selected = Optional<int>.empty();

      // Act
      final panel = mapper.toPanel(state, selected);

      // Assert
      expect(panel.stats, [
        const StatView('stat.goals', 2, total: Optional.of(5)),
      ]);
    });

    test('should_show_the_next_stack_of_a_real_game_when_game_starts', () {
      // Arrange
      final real = sortFixture().stateAfter(3, 0);

      // Act
      final panel = mapper.toPanel(real, const Optional.empty());

      // Assert
      final cell = panel.tray.items.single.shape.cells.single;
      expect(cell.layers, isNotEmpty);
      expect(cell.color, Optional.of(cell.layers.last));
    });
  });
}
