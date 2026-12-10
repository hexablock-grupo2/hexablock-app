import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/lines/lines_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/lines/lines_gesture_mapper.dart';
import 'package:hexa_adapters/src/variants/lines/lines_panel_mapper.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/variant_fixtures.dart';

void main() {
  final state = linesFixture().stateAfter(7, 0);

  group('LinesCellViewMapper', () {
    test('should_draw_colour_name_when_cell_holds_a_colour', () {
      // Arrange
      const mapper = LinesCellViewMapper();

      // Act
      final view = mapper.toCellView(const HexCoord(1, -1), TileColor.purple);

      // Assert
      expect(view, const CellView(q: 1, r: -1, color: Optional.of('purple')));
    });
  });

  group('LinesGestureMapper', () {
    const mapper = LinesGestureMapper();

    test('should_place_piece_at_anchor_when_tray_item_is_dropped', () {
      // Arrange
      const gesture = PlaceTrayItem(2, -1, 3);

      // Act
      final move = mapper.toMove(gesture, state);

      // Assert
      expect(move, const Optional.of(PlacePiece(2, HexCoord(-1, 3))));
    });

    test('should_ignore_gesture_when_it_is_not_a_tray_drop', () {
      // Arrange
      final gestures = <BoardGesture>[
        const TapCell(0, 0),
        const Swipe(1),
        const RotateTrayItem(0, clockwise: true),
      ];

      // Act
      final moves = gestures.map((gesture) => mapper.toMove(gesture, state));

      // Assert
      expect(moves, everyElement(const Optional<PlacePiece>.empty()));
    });
  });

  group('LinesPanelMapper', () {
    const mapper = LinesPanelMapper();

    test('should_show_every_tray_piece_in_its_colour_when_tray_is_full', () {
      // Arrange
      expect(state.tray, hasLength(3));

      // Act
      final panel = mapper.toPanel(state, const Optional.empty());

      // Assert
      expect(panel.tray.key, 'tray.pieces');
      expect(panel.tray.items, hasLength(3));
      for (var i = 0; i < 3; i++) {
        final piece = state.tray[i];
        final shape = piece.shape.placedAt(HexCoord.origin);
        final item = panel.tray.items[i];
        expect(item.shape.cells.map((cell) => HexCoord(cell.q, cell.r)), shape);
        expect(item.shape.cells.map((cell) => cell.color).toSet(), {
          Optional.of(piece.color.name),
        });
        expect(item.rotatable, isFalse);
      }
    });

    test('should_mark_only_the_picked_piece_when_a_tray_item_is_selected', () {
      // Arrange
      const selected = Optional.of(1);

      // Act
      final panel = mapper.toPanel(state, selected);

      // Assert
      expect(panel.tray.items.map((item) => item.selected), [
        false,
        true,
        false,
      ]);
    });

    test('should_show_the_streak_when_panel_is_built', () {
      // Arrange
      final streaking = LinesState(state.board(), state.tray, streak: 3);

      // Act
      final panel = mapper.toPanel(streaking, const Optional.empty());

      // Assert
      expect(panel.stats, [const StatView('stat.streak', 3)]);
    });

    test('should_show_a_shorter_tray_when_a_piece_was_placed', () {
      // Arrange
      final smaller = LinesState(
        state.board(),
        state.tray.sublist(1),
        streak: 0,
      );

      // Act
      final panel = mapper.toPanel(smaller, const Optional.empty());

      // Assert
      expect(panel.tray.items, hasLength(2));
    });
  });
}
