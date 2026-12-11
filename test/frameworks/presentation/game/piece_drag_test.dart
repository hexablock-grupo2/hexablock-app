import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/carried_piece.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_hud.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_tray.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/board_tap.dart';
import '../../../support/carry.dart';
import '../../../support/game_fakes.dart';
import '../../../support/game_stage.dart';
import '../../../support/pump_screen.dart';

/// Two rows of three cells, with nothing on them.
const _board = BoardView([
  CellView(q: 0, r: 0),
  CellView(q: 1, r: 0),
  CellView(q: 2, r: 0),
  CellView(q: 0, r: 1),
  CellView(q: 1, r: 1),
  CellView(q: 2, r: 1),
]);

/// A piece of two cells side by side.
const _pair = TrayItemView(
  shape: BoardView([
    CellView(q: 0, r: 0, color: Optional.of('red')),
    CellView(q: 1, r: 0, color: Optional.of('red')),
  ]),
  selected: false,
);

/// A piece with no cell on its anchor.
const _offAnchor = TrayItemView(
  shape: BoardView([
    CellView(q: 0, r: 1, color: Optional.of('blue')),
    CellView(q: 1, r: 1, color: Optional.of('blue')),
  ]),
  selected: false,
);

PanelView _tray(List<TrayItemView> items) =>
    PanelView(tray: TrayView('tray.pieces', items), stats: const []);

/// In this game a pair fits in the top row and nowhere else.
final _allowed = AllowedGestures(
  allowed: {
    for (final q in const [0, 1]) PlaceTrayItem(0, q, 0),
  },
  refused: {
    for (final q in const [-1, 2]) PlaceTrayItem(0, q, 0),
    for (final q in const [-1, 0, 1, 2]) PlaceTrayItem(0, q, 1),
  },
);

GameScreenState _state({
  List<TrayItemView> items = const [_pair],
  AllowedGestures? allowed,
  Optional<int> selectedTray = const Optional.empty(),
  bool busy = false,
  Optional<TurnAnimation> animation = const Optional.empty(),
}) => buildState(
  board: _board,
  panel: _tray(items),
  allowed: allowed ?? _allowed,
  selectedTray: selectedTray,
  busy: busy,
  animation: animation,
  showUndo: true,
  canUndo: true,
);

void main() {
  group('the outline', () {
    testWidgets('should_be_solid_when_the_piece_fits', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: 0);

      // Assert
      final outline = outlineOf(tester);
      final board = boardTopLeft(tester);
      expect(outline.fits, isTrue);
      expect(outline.filled, isTrue);
      expect(
        [for (final center in outline.centers) board + center],
        [boardCellCenter(tester, 1, 0), boardCellCenter(tester, 2, 0)],
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_be_dashed_when_the_piece_does_not_fit', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Assert
      expect(outlineOf(tester).fits, isFalse);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_move_when_the_piece_moves', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Act
      await carryTo(tester, gesture, q: 0, r: 0);

      // Assert
      expect(outlineOf(tester).fits, isTrue);
      expect(
        boardTopLeft(tester) + outlineOf(tester).centers.first,
        boardCellCenter(tester, 0, 0),
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_piece_is_over_nothing', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await carryTo(tester, gesture, q: 1, r: -1);

      // Assert
      expect(findOutline(), findsNothing);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_game_was_not_asked', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state(allowed: const AllowedGestures()));
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Assert
      expect(findOutline(), findsNothing);
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_when_the_piece_is_dropped', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(findOutline(), findsNothing);
    });

    testWidgets('should_cover_the_cells_when_none_is_on_the_anchor', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(
        tester,
        _state(
          items: const [_offAnchor],
          allowed: AllowedGestures(
            // ignore: prefer_const_constructors
            allowed: {PlaceTrayItem(0, 1, -1)},
          ),
        ),
      );
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: -1);

      // Assert
      expect(outlineOf(tester).fits, isTrue);
      expect(
        boardTopLeft(tester) + outlineOf(tester).centers.first,
        boardCellCenter(tester, 1, 0),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(stage.game.played, [const PlaceTrayItem(0, 1, -1)]);
    });
  });

  group('a drop', () {
    testWidgets('should_place_the_piece_when_it_fits', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
      expect(stage.heard, isNot(contains('rejected')));
    });

    testWidgets('should_take_the_nearest_fitting_cell_when_slightly_off', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);
      final size = outlineOf(tester).cellSize;

      // Act
      // From a cell of the bottom row, where it does not fit, up and left.
      await gesture.moveBy(Offset(-0.35, -0.65) * size);
      await tester.pump();
      final fits = outlineOf(tester).fits;
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(fits, isTrue);
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
    });

    testWidgets('should_not_ask_the_game_when_the_drop_is_refused', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);
      stage.forget();

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, ['rejected']);
      expect(stage.buzzes, ['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('should_not_ask_the_game_when_it_is_over_nothing', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: -1);
      stage.forget();

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, ['rejected']);
    });

    testWidgets('should_tell_the_screen_reader_when_a_move_is_refused', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.announced(), ['That move is not allowed.']);
      expect(find.byKey(AlertLayer.cardKey), findsNothing);
    });

    testWidgets(
      'should_leave_the_sound_to_the_game_when_it_refuses_an_unknown_drop',
      (tester) async {
        // Arrange
        final stage = GameStage(
          tester,
          _state(allowed: const AllowedGestures()),
        );
        await stage.open();
        stage.game.playFailure = AppError.rejected(
          const RejectionReason('piece-does-not-fit'),
        );
        final gesture = await carryPiece(tester, q: 0, r: 0);
        stage.forget();

        // Act
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert
        expect(stage.game.played, [const PlaceTrayItem(0, 0, 0)]);
        expect(stage.heard, isEmpty);
        expect(stage.buzzes, ['HapticFeedbackType.mediumImpact']);
        expect(stage.announced(), ['That piece does not fit there.']);
        expect(find.byKey(AlertLayer.cardKey), findsNothing);
      },
    );

    testWidgets('should_show_a_card_when_saving_fails', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      stage.game.playFailure = const AppError.storageUnavailable();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(AlertLayer.cardKey), findsOneWidget);
      expect(stage.announced(), isEmpty);
    });

    testWidgets('should_end_the_last_animation_when_the_piece_is_placed', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      stage.game.emit(
        _state(
          animation: const Optional.of(
            TurnAnimation(
              length: Duration(seconds: 2),
              cues: [SoundCue(at: Duration(seconds: 1), sound: 'late')],
            ),
          ),
        ),
      );
      await tester.pump();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pump(const Duration(seconds: 3));

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 0, 0)]);
      expect(stage.heard, isNot(contains('late')));
      await tester.pumpAndSettle();
    });

    testWidgets('should_not_place_when_the_drag_is_cancelled', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);
      stage.forget();

      // Act
      await gesture.cancel();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, isEmpty);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_be_quiet_when_it_is_over_the_top_bar', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);
      stage.forget();

      // Act
      await gesture.moveTo(tester.getCenter(find.byType(AppBar)));
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, isEmpty);
      expect(stage.heard, isEmpty);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_place_nothing_when_the_game_is_busy', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);
      stage.game.emit(_state(busy: true));
      await tester.pump();
      final outlines = findOutline().evaluate().length;

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(outlines, 1);
      expect(stage.game.played, isEmpty);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_place_nothing_when_the_tray_changes_during_a_drag', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await tester.tap(find.byTooltip('Undo'), pointer: 9);
      stage.game.emit(_state(items: const [_offAnchor]));
      await tester.pump();
      final outlines = findOutline().evaluate().length;
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.undone, 1);
      expect(outlines, 0);
      expect(stage.game.played, isEmpty);
      expect(stage.heard, isNot(contains('rejected')));
    });

    testWidgets('should_forget_the_drag_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await tester.tap(find.byTooltip('Pause'), pointer: 9);
      await tester.pump();
      final forgotten = carriedPiece(tester) == null;
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(forgotten, isTrue);
      expect(stage.game.played, isEmpty);
    });

    testWidgets('should_forget_the_drag_when_the_app_is_hidden', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      final forgotten = carriedPiece(tester) == null;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.paused, 1);
      expect(forgotten, isTrue);
      expect(stage.game.played, isEmpty);
    });

    testWidgets('should_not_fail_when_the_screen_closes_during_the_way_back', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 1, r: 1);
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final isGoingBack = carriedPiece(tester) != null;

      // Act
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(isGoingBack, isTrue);
      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should_forget_the_drag_when_the_screen_closes', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await tester.pumpWidget(const SizedBox());
      await gesture.moveBy(const Offset(10, 10));
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(stage.game.played, isEmpty);
    });

    testWidgets(
      'should_keep_the_first_piece_when_a_second_finger_drags_another',
      (tester) async {
        // Arrange
        final stage = GameStage(
          tester,
          _state(items: const [_pair, _offAnchor]),
        );
        await stage.open();
        final first = await carryPiece(tester, q: 1, r: 0);
        final slot = tester.getCenter(find.byType(Draggable<int>).at(1));

        // Act
        final second = await tester.startGesture(slot, pointer: 9);
        await second.moveTo(boardCellCenter(tester, 0, 1));
        await tester.pump();
        final carried = carriedPiece(tester)!.index;
        await second.up();
        await tester.pump();
        final playedBySecond = [...stage.game.played];
        await first.up();
        await tester.pumpAndSettle();

        // Assert
        expect(carried, 0);
        expect(playedBySecond, isEmpty);
        expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
        expect(stage.heard, ['pick']);
      },
    );
  });

  group('a carried piece', () {
    testWidgets('should_land_where_the_piece_is_when_it_is_dropped', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await pickPiece(tester);
      final board = boardCellCenter(tester, 1, 0);
      final size = boardCellCenter(tester, 0, 1).dy - board.dy;

      // Act
      // The finger is under the middle of the two cells, 70 pixels below
      // their bottom edge.
      final width = boardCellCenter(tester, 2, 0).dx - board.dx;
      await gesture.moveTo(board + Offset(width / 2, size / 1.5 + pickupLift));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
    });

    for (final (name, screen) in [
      ('portrait', smallPhone),
      ('landscape', smallPhone.flipped),
    ]) {
      testWidgets('should_reach_the_last_row_when_in_$name', (tester) async {
        // Arrange
        // A board as high as its room, so its last row is at the bottom.
        final stage = GameStage(
          tester,
          buildState(
            board: BoardView([
              for (var r = 0; r < 9; r++) CellView(q: -r ~/ 2, r: r),
            ]),
            panel: _tray(const [_pair]),
            allowed: AllowedGestures(refused: {const PlaceTrayItem(0, -4, 8)}),
          ),
        );
        await stage.open(size: screen);
        final gesture = await pickPiece(tester);
        final last =
            (boardCellCenter(tester, -4, 8) + boardCellCenter(tester, -3, 8)) /
            2;

        // Act
        final landings = <BoardGesture>[];
        for (var y = last.dy; y < screen.height - 8; y += 4) {
          await gesture.moveTo(Offset(last.dx, y));
          landings.add(carriedPiece(tester)!.landing.gesture);
        }

        // Assert
        expect(landings, contains(const PlaceTrayItem(0, -4, 8)));
        await gesture.cancel();
        await tester.pumpAndSettle();
      });
    }

    testWidgets('should_start_in_any_direction_when_the_tray_does_not_scroll', (
      tester,
    ) async {
      for (final way in const [
        Offset(30, 0),
        Offset(-30, 0),
        Offset(0, 30),
        Offset(0, -30),
      ]) {
        // Arrange
        final stage = GameStage(tester, _state());
        await stage.open();
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(Draggable<int>)),
        );

        // Act
        await gesture.moveBy(way);
        await carryTo(tester, gesture, q: 0, r: 0);
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert
        expect(stage.game.played, [const PlaceTrayItem(0, 0, 0)]);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('should_still_scroll_when_the_tray_has_many_pieces', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state(items: List.filled(8, _pair)));
      await stage.open();
      final slot = find.byType(Draggable<int>).at(1);
      final before = tester.getCenter(slot);

      // Act
      await tester.drag(slot, const Offset(-100, 0));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getCenter(slot).dx, lessThan(before.dx));
      expect(stage.heard, isEmpty);
    });

    for (final (name, step, heard) in const [
      ('scroll_when_one_of_many_moves_sideways', Offset(-6, -3), <String>[]),
      ('be_picked_up_when_one_of_many_moves_up', Offset(-3, -6), ['pick']),
    ]) {
      testWidgets('should_$name', (tester) async {
        // Arrange
        final stage = GameStage(tester, _state(items: List.filled(8, _pair)));
        await stage.open();
        final slot = find.byType(Draggable<int>).at(1);
        final before = tester.getCenter(slot);

        // Act
        final gesture = await tester.startGesture(before);
        for (var i = 0; i < 8; i++) {
          await gesture.moveBy(step);
        }
        await tester.pump();
        final after = tester.getCenter(slot);
        await gesture.cancel();
        await tester.pumpAndSettle();

        // Assert
        expect(stage.heard, heard);
        expect(after == before, heard.isNotEmpty);
      });
    }

    testWidgets('should_be_picked_up_when_the_finger_goes_down', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Draggable<int>)),
      );
      await tester.pump();

      // Assert
      final piece = carriedPiece(tester)!;
      final width =
          boardCellCenter(tester, 1, 0) - boardCellCenter(tester, 0, 0);
      expect(
        piece.place.centerOf(1, 0) - piece.place.origin,
        offsetMoreOrLessEquals(width, epsilon: 0.01),
      );
      expect(stage.heard, ['pick']);
      expect(stage.buzzes, ['HapticFeedbackType.lightImpact']);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    for (final (name, way) in const [
      ('does_not_move', Offset.zero),
      ('hardly_moves', Offset(4, -6)),
    ]) {
      testWidgets('should_only_be_selected_when_the_finger_$name', (
        tester,
      ) async {
        // Arrange
        final stage = GameStage(tester, _state());
        await stage.open();

        // Act
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(Draggable<int>)),
        );
        await gesture.moveBy(way);
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert
        expect(stage.game.selected, [const Optional.of(0)]);
        expect(stage.game.played, isEmpty);
        expect(stage.heard, ['pick']);
        expect(carriedPiece(tester), isNull);
      });
    }

    testWidgets('should_not_be_selected_when_the_finger_moves', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      await tester.drag(
        find.byType(Draggable<int>),
        const Offset(0, -10),
        touchSlopY: 0,
      );
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.selected, isEmpty);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_go_back_when_the_system_takes_the_finger_away', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Draggable<int>)),
      );
      await tester.pump();

      // Act
      await gesture.cancel();
      await tester.pumpAndSettle();

      // Assert
      expect(carriedPiece(tester), isNull);
      expect(stage.game.selected, isEmpty);
      expect(stage.game.played, isEmpty);
    });

    testWidgets('should_follow_the_finger_that_moves_when_two_hold_it', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final slot = tester.getCenter(find.byType(Draggable<int>));
      final resting = await tester.startGesture(slot, pointer: 8);
      final moving = await tester.startGesture(
        slot + const Offset(20, 0),
        pointer: 9,
      );

      // Act
      await moving.moveBy(const Offset(0, -30));
      await carryTo(tester, moving, q: 1, r: 0);
      await resting.moveBy(const Offset(2, 0));
      await resting.up();
      await moving.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_be_as_big_as_the_board_when_the_phone_turns', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state(allowed: const AllowedGestures()));
      await stage.open(size: smallPhone.flipped);
      final gesture = await carryPiece(tester, q: 0, r: 0);
      final before = carriedPiece(tester)!;

      // Act
      setScreenSize(tester, smallPhone);
      await tester.pumpAndSettle();
      final after = carriedPiece(tester)!;
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      final width =
          boardCellCenter(tester, 1, 0) - boardCellCenter(tester, 0, 0);
      expect(after.place.size, isNot(closeTo(before.place.size, 1)));
      expect(
        after.place.centerOf(1, 0) - after.place.origin,
        offsetMoreOrLessEquals(width, epsilon: 0.01),
      );
      expect(carriedPiece(tester), isNull);
    });

    for (final (name, screen) in [
      ('portrait', smallPhone),
      ('landscape', smallPhone.flipped),
    ]) {
      testWidgets('should_not_paint_the_screen_again_when_it_moves_in_$name', (
        tester,
      ) async {
        // Arrange
        final stage = GameStage(tester, _state());
        await stage.open(size: screen);
        final gesture = await carryPiece(tester, q: 0, r: 0);
        await tester.pumpAndSettle();
        final painted = <RenderObject>{};
        debugOnProfilePaint = painted.add;

        // Act
        await carryTo(tester, gesture, q: 1, r: 0);
        debugOnProfilePaint = null;

        // Assert
        bool isPainted(Finder widget) => tester
            .renderObjectList(widget)
            .any((drawn) => painted.contains(drawn));
        final pieces = find.descendant(
          of: find.byType(Scaffold),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is HexBoardPainter,
          ),
        );
        expect(isPainted(findOutline()), isTrue);
        expect(pieces, findsNWidgets(2));
        expect(isPainted(pieces), isFalse);
        expect(isPainted(find.byType(AppBar)), isFalse);
        expect(isPainted(find.byType(GameHud)), isFalse);
        expect(isPainted(find.byType(GameTray)), isFalse);
        await gesture.cancel();
        await tester.pumpAndSettle();
      });
    }

    for (final count in [1, 8]) {
      testWidgets('should_play_pick_once_when_one_of_${count}_is_dragged', (
        tester,
      ) async {
        // Arrange
        final stage = GameStage(
          tester,
          _state(items: List.filled(count, _pair)),
        );
        await stage.open();

        // Act
        final gesture = await carryPiece(tester, q: 0, r: 0);

        // Assert
        expect(stage.heard, ['pick']);
        await gesture.cancel();
        await tester.pumpAndSettle();
      });
    }

    testWidgets('should_not_be_picked_up_when_the_tray_is_disabled', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state(busy: true));
      await stage.open();

      // Act
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Draggable<int>)),
      );
      await gesture.moveBy(const Offset(0, -100));
      await tester.pump();

      // Assert
      expect(stage.heard, isEmpty);
      expect(carriedPiece(tester), isNull);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('should_pop_up_when_it_is_picked_up', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Draggable<int>)),
      );
      await tester.pump();
      final start = drawnPiece(tester).size;
      await tester.pump(const Duration(milliseconds: 85));
      final bigger = drawnPiece(tester).size;
      await tester.pump(const Duration(milliseconds: 46));
      final end = drawnPiece(tester).size;

      // Assert
      final size = carriedPiece(tester)!.place.size;
      expect(start, closeTo(size / 2, 0.01));
      expect(bigger, greaterThan(size));
      expect(end, size);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('should_shake_and_fly_back_when_it_is_refused', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final slot = tester.getRect(find.byType(Draggable<int>));
      final gesture = await carryPiece(tester, q: 1, r: 1);
      await tester.pump(const Duration(milliseconds: 200));
      final place = drawnPiece(tester);

      // Act
      await gesture.up();
      final shaken = <double>{};
      await tester.pump();
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(drawnPiece(tester).origin.dy, place.origin.dy);
        shaken.add(drawnPiece(tester).origin.dx - place.origin.dx);
      }
      await tester.pump(const Duration(milliseconds: 250));
      final last = drawnPiece(tester);
      await tester.pump(const Duration(milliseconds: 1));

      // Assert
      // Not every frame is drawn, so it may not be seen at its farthest.
      expect(shaken.reduce(math.min), closeTo(-9, 2.5));
      expect(shaken.reduce(math.max), closeTo(9, 2.5));
      expect(last.size, lessThan(place.size));
      expect(slot.contains(last.origin), isTrue);
      expect(findOutline(), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_be_picked_up_again_when_it_is_flying_back', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final first = await carryPiece(tester, q: 1, r: 1);
      await first.up();
      await tester.pump(const Duration(milliseconds: 100));

      // Act
      final second = await carryPiece(tester, q: 1, r: 0);
      await second.up();
      await tester.pumpAndSettle();

      // Assert
      expect(stage.game.played, [const PlaceTrayItem(0, 1, 0)]);
    });

    testWidgets('should_shake_in_the_tray_when_a_tap_on_the_board_is_refused', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(
        tester,
        _state(selectedTray: const Optional.of(0)),
      );
      stage.game.playFailure = AppError.rejected(
        const RejectionReason('piece-does-not-fit'),
      );
      await stage.open();
      final piece = find.descendant(
        of: find.byType(Draggable<int>),
        matching: find.byType(Opacity),
      );
      final place = tester.getTopLeft(piece);

      // Act
      await tester.tapAt(boardCellCenter(tester, 0, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final shaken = tester.getTopLeft(piece);
      await tester.pumpAndSettle();

      // Assert
      expect(shaken.dx, isNot(closeTo(place.dx, 1)));
      expect(tester.getTopLeft(piece), place);
    });

    testWidgets('should_stay_where_it_is_when_the_game_has_not_answered', (
      tester,
    ) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final answer = Completer<void>();
      stage.game.playGate = answer.future;
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Act
      await gesture.up();
      await tester.pump();
      final outlines = findOutline().evaluate().length;
      answer.complete();
      await tester.pumpAndSettle();

      // Assert
      expect(outlines, 1);
      expect(carriedPiece(tester), isNull);
    });

    testWidgets('should_not_move_by_itself_when_animations_are_removed', (
      tester,
    ) async {
      // Arrange
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final stage = GameStage(tester, _state());
      await stage.open();

      // Act
      final gesture = await carryPiece(tester, q: 1, r: 1);
      final size = drawnPiece(tester).size;
      final place = carriedPiece(tester)!.place;
      await gesture.up();
      await tester.pump();

      // Assert
      expect(size, place.size);
      expect(carriedPiece(tester), isNull);
      expect(stage.heard, ['pick', 'rejected']);
    });

    testWidgets('should_fade_in_the_tray_when_it_is_carried', (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      double opacity() => tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(Draggable<int>),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;
      final before = opacity();

      // Act
      final gesture = await carryPiece(tester, q: 0, r: 0);

      // Assert
      expect(before, 1);
      expect(opacity(), 0.3);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    });
  });
}
