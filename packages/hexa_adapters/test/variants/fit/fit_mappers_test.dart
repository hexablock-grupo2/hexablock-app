import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/fit/fit_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/fit/fit_gesture_mapper.dart';
import 'package:hexa_adapters/src/variants/fit/fit_panel_mapper.dart';
import 'package:hexa_adapters/src/variants/fit/fit_tray.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/variant_fixtures.dart';

/// The state of the test level after [moves], played on a new game.
FitState _stateAfter(List<FitMove> moves) {
  final at = DateTime.utc(2026, 12, 10);
  final session = fitFixture().newGame(1, at);
  for (final move in moves) {
    if (!session.play(move, at).isSuccess) {
      throw StateError('The test move was refused: $move');
    }
  }
  return session.current().state;
}

// Pieces 1 and 3 are on the figure; pieces 2 and 4 are in the tray.
final _placed = [
  const PlaceFitPiece(PieceId(1), HexCoord(0, 0)),
  const PlaceFitPiece(PieceId(3), HexCoord(-1, 0)),
];

void main() {
  final fresh = _stateAfter(const []);
  final withPlaced = _stateAfter(_placed);

  group('fitTray', () {
    test('should_offer_every_piece_in_level_order_when_none_is_placed', () {
      // Arrange
      final state = fresh;

      // Act
      final tray = fitTray(state);

      // Assert
      expect(tray.map((piece) => piece.id.value), [1, 2, 3, 4]);
    });

    test('should_skip_placed_pieces_when_some_are_on_the_figure', () {
      // Arrange
      final state = withPlaced;

      // Act
      final tray = fitTray(state);

      // Assert
      expect(tray.map((piece) => piece.id.value), [2, 4]);
    });

    test('should_offer_the_piece_again_when_it_was_taken_off', () {
      // Arrange
      final state = _stateAfter([..._placed, const RemoveFitPiece(PieceId(1))]);

      // Act
      final tray = fitTray(state);

      // Assert
      expect(tray.map((piece) => piece.id.value), [1, 2, 4]);
    });
  });

  group('FitCellViewMapper', () {
    test('should_say_cells_cannot_stack_when_the_variant_is_fit', () {
      // Arrange
      const mapper = FitCellViewMapper();

      // Act
      final stacks = mapper.cellsCanStack;

      // Assert
      expect(stacks, isFalse);
    });

    test('should_draw_piece_colour_when_cell_is_covered', () {
      // Arrange
      const mapper = FitCellViewMapper();

      // Act
      final view = mapper.toCellView(const HexCoord(1, 0), const PieceId(3));

      // Assert
      expect(view, const CellView(q: 1, r: 0, color: Optional.of('piece-3')));
    });
  });

  group('FitGestureMapper', () {
    const mapper = FitGestureMapper();

    test('should_place_tray_piece_at_anchor_when_tray_item_is_dropped', () {
      // Arrange
      const gesture = PlaceTrayItem(0, 1, -1);

      // Act
      final move = mapper.toMove(gesture, fresh);

      // Assert
      expect(
        move,
        const Optional.of(PlaceFitPiece(PieceId(1), HexCoord(1, -1))),
      );
    });

    test('should_pick_piece_from_the_unplaced_tray_when_one_is_placed', () {
      // Arrange
      const gesture = PlaceTrayItem(0, 0, 0);

      // Act
      final move = mapper.toMove(gesture, withPlaced);

      // Assert
      expect(
        move,
        const Optional.of(PlaceFitPiece(PieceId(2), HexCoord.origin)),
      );
    });

    test('should_remove_piece_when_a_covered_cell_is_tapped', () {
      // Arrange
      const gesture = TapCell(1, 0);

      // Act
      final move = mapper.toMove(gesture, withPlaced);

      // Assert
      expect(move, const Optional.of(RemoveFitPiece(PieceId(1))));
    });

    test('should_ignore_tap_when_the_cell_is_free_or_off_the_figure', () {
      // Arrange
      const free = TapCell(0, 1);
      const outside = TapCell(5, 5);

      // Act
      final onFree = mapper.toMove(free, withPlaced);
      final onOutside = mapper.toMove(outside, withPlaced);

      // Assert
      expect(onFree, const Optional<FitMove>.empty());
      expect(onOutside, const Optional<FitMove>.empty());
    });

    test('should_rotate_clockwise_when_tray_item_is_rotated_clockwise', () {
      // Arrange
      const gesture = RotateTrayItem(1, clockwise: true);

      // Act
      final move = mapper.toMove(gesture, withPlaced);

      // Assert
      expect(
        move,
        const Optional.of(
          RotateFitPiece(PieceId(4), RotationDirection.clockwise),
        ),
      );
    });

    test('should_rotate_counterclockwise_when_tray_item_is_rotated_back', () {
      // Arrange
      const gesture = RotateTrayItem(1, clockwise: false);

      // Act
      final move = mapper.toMove(gesture, withPlaced);

      // Assert
      expect(
        move,
        const Optional.of(
          RotateFitPiece(PieceId(4), RotationDirection.counterclockwise),
        ),
      );
    });

    test('should_ignore_gesture_when_tray_index_is_outside_the_tray', () {
      // Arrange
      final gestures = <BoardGesture>[
        const PlaceTrayItem(2, 0, 0),
        const PlaceTrayItem(-1, 0, 0),
        const RotateTrayItem(2, clockwise: true),
      ];

      // Act
      final moves = gestures.map(
        (gesture) => mapper.toMove(gesture, withPlaced),
      );

      // Assert
      expect(moves, everyElement(const Optional<FitMove>.empty()));
    });

    test('should_ignore_swipe_when_game_is_fit', () {
      // Arrange
      const gesture = Swipe(0);

      // Act
      final move = mapper.toMove(gesture, fresh);

      // Assert
      expect(move, const Optional<FitMove>.empty());
    });
  });

  group('FitPanelMapper', () {
    const panelMapper = FitPanelMapper();
    const gestureMapper = FitGestureMapper();

    test('should_index_tray_like_gesture_mapper_when_fit_has_placed_piece', () {
      // Arrange
      final state = withPlaced;

      // Act
      final panel = panelMapper.toPanel(state, const Optional.empty());

      // Assert
      expect(panel.tray.items, hasLength(2));
      for (var i = 0; i < panel.tray.items.length; i++) {
        final move = gestureMapper.toMove(PlaceTrayItem(i, 0, 0), state);
        final piece = switch (move) {
          Present(value: PlaceFitPiece(:final piece)) => piece,
          _ => fail('Tray item $i did not map to a placement: $move'),
        };
        final colours = panel.tray.items[i].shape.cells
            .map((cell) => cell.color)
            .toSet();
        expect(colours, {Optional.of('piece-${piece.value}')});
      }
    });

    test(
      'should_draw_each_piece_as_the_player_turned_it_when_it_was_rotated',
      () {
        // Arrange
        final turned = _stateAfter([
          const RotateFitPiece(PieceId(1), RotationDirection.clockwise),
        ]);
        final original = panelMapper.toPanel(fresh, const Optional.empty());

        // Act
        final panel = panelMapper.toPanel(turned, const Optional.empty());

        // Assert
        expect(
          panel.tray.items.first.shape,
          isNot(original.tray.items.first.shape),
        );
        expect(panel.tray.items.skip(1), original.tray.items.skip(1));
      },
    );

    test('should_count_placed_pieces_over_all_pieces_when_some_are_placed', () {
      // Arrange
      final state = withPlaced;

      // Act
      final panel = panelMapper.toPanel(state, const Optional.empty());

      // Assert
      expect(panel.stats, [
        const StatView('stat.pieces', 2, total: Optional.of(4)),
      ]);
    });

    test('should_offer_rotation_and_mark_the_picked_piece_when_selected', () {
      // Arrange
      const selected = Optional.of(1);

      // Act
      final panel = panelMapper.toPanel(fresh, selected);

      // Assert
      expect(panel.tray.key, 'tray.pieces');
      expect(panel.tray.items.map((item) => item.selected), [
        false,
        true,
        false,
        false,
      ]);
      expect(panel.tray.items.every((item) => item.rotatable), isTrue);
    });

    test('should_show_an_empty_tray_when_every_piece_is_placed', () {
      // Arrange
      final covered = _fullyPlaced(fresh);

      // Act
      final panel = panelMapper.toPanel(covered, const Optional.empty());

      // Assert
      expect(panel.tray.items, isEmpty);
      expect(panel.stats.single.value, 4);
    });
  });
}

/// A state where every piece covers some cell of the figure, by putting each
/// piece id on its own cell. It does not need to be a legal arrangement: the
/// panel only reads which ids the board holds.
FitState _fullyPlaced(FitState state) {
  var board = state.board();
  final cells = cellsOf(board);
  for (var i = 0; i < state.pieces.length; i++) {
    board = board.put(cells[i], state.pieces[i].id);
  }
  return FitState(board, pieces: state.pieces);
}
