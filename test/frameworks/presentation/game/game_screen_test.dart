import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_tray.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/board_tap.dart';
import '../../../support/game_fakes.dart';
import '../../../support/hexa_fit_15_figure.dart';
import '../../../support/pump_screen.dart';

const _level = LevelId('hexa-fit-04');

TrayItemView _piece({bool selected = false, bool rotatable = true}) =>
    TrayItemView(
      shape: const BoardView([
        CellView(q: 0, r: 0, color: Optional.of('piece-1')),
        CellView(q: 1, r: 0, color: Optional.of('piece-1')),
      ]),
      selected: selected,
      rotatable: rotatable,
    );

PanelView _trayPanel({int pieces = 3, bool rotatable = true}) => PanelView(
  tray: TrayView('tray.pieces', [
    for (var i = 0; i < pieces; i++) _piece(rotatable: rotatable),
  ]),
  stats: const [StatView('stat.pieces', 2, total: Optional.of(9))],
);

Future<void> _pump(
  WidgetTester tester,
  FakeGameViewModel viewModel, {
  GameLaunch launch = const ShowRunningGame(),
  void Function(GameResult)? onFinished,
  VoidCallback? onExit,
  Locale locale = const Locale('en'),
  DateTime Function()? now,
  bool settle = true,
  Size size = smallPhone,
  double textScale = 1.0,
}) => pumpScreen(
  tester,
  GameScreen(
    viewModel: viewModel,
    launch: launch,
    onFinished: onFinished ?? (_) {},
    onExit: onExit ?? () {},
    now: now ?? DateTime.now,
  ),
  locale: locale,
  settle: settle,
  size: size,
  textScale: textScale,
);

IconButton _barButton(WidgetTester tester, String tooltip) => tester
    .widget<IconButton>(find.widgetWithIcon(IconButton, _iconOf(tooltip)));

IconData _iconOf(String tooltip) => switch (tooltip) {
  'Undo' => Icons.undo_rounded,
  'Redo' => Icons.redo_rounded,
  _ => Icons.pause_rounded,
};

void main() {
  group('hud', () {
    testWidgets('should_show_score_moves_and_panel_values_when_game_is_shown', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(score: 1250, moves: 7, panel: _trayPanel()),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.text('POINTS'), findsOneWidget);
      expect(find.text('1,250'), findsOneWidget);
      expect(find.text('MOVES'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('PIECES'), findsWidgets);
      expect(find.text('2/9'), findsOneWidget);
    });

    testWidgets('should_show_the_key_when_a_hud_value_has_no_translation', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          panel: const PanelView(
            tray: TrayView.none,
            stats: [StatView('stat.mystery', 4)],
          ),
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.text('stat.mystery'), findsOneWidget);
    });

    testWidgets('should_show_the_time_when_the_variant_has_a_stopwatch', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(playedTime: const Optional.of(Duration(seconds: 65))),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.text('TIME'), findsOneWidget);
      expect(find.text('1:05'), findsOneWidget);
    });

    testWidgets('should_hide_the_time_when_the_variant_has_no_stopwatch', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.text('TIME'), findsNothing);
    });

    testWidgets('should_advance_the_time_when_the_timer_is_running', (
      tester,
    ) async {
      // Arrange
      final start = DateTime(2026, 12, 12, 10);
      var clock = start;
      final viewModel = FakeGameViewModel(
        buildState(
          playedTime: const Optional.of(Duration(seconds: 60)),
          capturedAt: start,
          timerRunning: true,
        ),
      );
      await _pump(tester, viewModel, now: () => clock);

      // Act
      clock = start.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.text('1:03'), findsOneWidget);
    });

    testWidgets('should_freeze_the_time_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final start = DateTime(2026, 12, 12, 10);
      var clock = start;
      final viewModel = FakeGameViewModel(
        buildState(
          playedTime: const Optional.of(Duration(seconds: 60)),
          capturedAt: start,
          timerRunning: true,
        ),
      );
      await _pump(tester, viewModel, now: () => clock);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();

      // Act
      clock = start.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 5));

      // Assert
      expect(find.text('1:00'), findsOneWidget);
    });
  });

  group('undo and redo', () {
    testWidgets('should_hide_undo_and_redo_when_the_variant_has_none', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byTooltip('Undo'), findsNothing);
      expect(find.byTooltip('Redo'), findsNothing);
    });

    testWidgets('should_show_only_undo_when_the_variant_has_one_undo', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(showUndo: true, canUndo: true),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byTooltip('Undo'), findsOneWidget);
      expect(find.byTooltip('Redo'), findsNothing);
    });

    testWidgets('should_call_undo_and_redo_when_their_buttons_are_tapped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          showUndo: true,
          showRedo: true,
          canUndo: true,
          canRedo: true,
        ),
      );
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byTooltip('Undo'));
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();

      // Assert
      expect(viewModel.undone, 1);
      expect(viewModel.redone, 1);
    });

    testWidgets('should_disable_the_buttons_when_nothing_can_be_undone', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(showUndo: true, showRedo: true),
      );
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byTooltip('Undo'));
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();

      // Assert
      expect(viewModel.undone, 0);
      expect(viewModel.redone, 0);
    });

    testWidgets('should_disable_the_buttons_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          showUndo: true,
          showRedo: true,
          canUndo: true,
          canRedo: true,
          paused: true,
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(_barButton(tester, 'Undo').onPressed, isNull);
      expect(_barButton(tester, 'Redo').onPressed, isNull);
    });

    testWidgets('should_disable_the_buttons_when_the_game_is_finished', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          showUndo: true,
          showRedo: true,
          canUndo: true,
          canRedo: true,
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult()),
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(_barButton(tester, 'Undo').onPressed, isNull);
      expect(_barButton(tester, 'Redo').onPressed, isNull);
    });

    testWidgets('should_enable_the_buttons_when_the_game_is_running', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          showUndo: true,
          showRedo: true,
          canUndo: true,
          canRedo: true,
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(_barButton(tester, 'Undo').onPressed, isNotNull);
      expect(_barButton(tester, 'Redo').onPressed, isNotNull);
    });
  });

  group('tray', () {
    testWidgets('should_hide_the_tray_when_the_variant_offers_nothing', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byType(Draggable<int>), findsNothing);
      expect(find.byTooltip('Rotate clockwise'), findsNothing);
    });

    testWidgets('should_title_the_tray_by_its_key_when_pieces_are_offered', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          panel: PanelView(
            tray: TrayView('tray.nextStack', [_piece()]),
            stats: const [],
          ),
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      final title = find.descendant(
        of: find.byType(GameTray),
        matching: find.text('NEXT STACK'),
      );
      expect(title, findsOneWidget);
      expect(find.byType(Draggable<int>), findsOneWidget);
    });

    testWidgets(
      'should_title_the_tray_in_spanish_when_the_language_is_spanish',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));

        // Act
        await _pump(tester, viewModel, locale: const Locale('es'));

        // Assert
        final title = find.descendant(
          of: find.byType(GameTray),
          matching: find.text('PIEZAS'),
        );
        expect(title, findsOneWidget);
      },
    );

    testWidgets('should_show_the_key_as_the_title_when_it_has_no_text', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          panel: PanelView(
            tray: TrayView('tray.mystery', [_piece()]),
            stats: const [],
          ),
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.text('tray.mystery'), findsOneWidget);
    });

    testWidgets('should_offer_one_draggable_for_each_piece_in_the_tray', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byType(Draggable<int>), findsNWidgets(3));
    });

    testWidgets('should_rotate_clockwise_when_clockwise_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byTooltip('Rotate clockwise').at(1));
      await tester.pump();

      // Assert
      expect(viewModel.played, [const RotateTrayItem(1, clockwise: true)]);
    });

    testWidgets(
      'should_rotate_counterclockwise_when_counterclockwise_button_is_tapped',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
        await _pump(tester, viewModel);

        // Act
        await tester.tap(find.byTooltip('Rotate counterclockwise').at(2));
        await tester.pump();

        // Assert
        expect(viewModel.played, [const RotateTrayItem(2, clockwise: false)]);
      },
    );

    testWidgets('should_show_both_rotate_buttons_when_the_piece_can_turn', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(panel: _trayPanel(pieces: 1)),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byTooltip('Rotate clockwise'), findsOneWidget);
      expect(find.byTooltip('Rotate counterclockwise'), findsOneWidget);
    });

    testWidgets('should_hide_rotate_buttons_when_the_piece_cannot_turn', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(panel: _trayPanel(rotatable: false)),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(find.byTooltip('Rotate clockwise'), findsNothing);
      expect(find.byTooltip('Rotate counterclockwise'), findsNothing);
    });

    testWidgets('should_select_the_piece_when_it_is_tapped', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byType(Draggable<int>).at(1));
      await tester.pump();

      // Assert
      expect(viewModel.selected, [const Optional.of(1)]);
    });

    testWidgets('should_clear_the_choice_when_the_selected_piece_is_tapped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          panel: PanelView(
            tray: TrayView('tray.pieces', [_piece(selected: true)]),
            stats: const [],
          ),
        ),
      );
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byType(Draggable<int>).first);
      await tester.pump();

      // Assert
      expect(viewModel.selected, [const Optional.empty()]);
    });

    testWidgets('should_place_the_piece_when_it_is_dropped_on_a_cell', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);
      final from = tester.getCenter(find.byType(Draggable<int>).at(1));
      final target = boardCellCenter(tester, 1, 0);

      // Act
      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
      await gesture.moveTo(target);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.played, [const PlaceTrayItem(1, 1, 0)]);
    });

    testWidgets(
      'should_preview_the_cells_when_a_piece_is_dragged_over_the_board',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
        await _pump(tester, viewModel);
        final from = tester.getCenter(find.byType(Draggable<int>).first);
        final preview = find.descendant(
          of: find.byType(HexBoardView),
          matching: find.byType(Opacity),
        );

        // Act
        final gesture = await tester.startGesture(from);
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        final beforeBoard = preview.evaluate().length;
        await gesture.moveTo(boardCellCenter(tester, 0, 0));
        await tester.pump();

        // Assert
        expect(beforeBoard, 0);
        expect(preview, findsOneWidget);
        final painter =
            tester
                    .widget<CustomPaint>(
                      find.descendant(
                        of: preview,
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as HexBoardPainter;
        expect(
          {for (final cell in painter.board.cells) (cell.q, cell.r)},
          {(0, 0), (1, 0)},
        );
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'should_move_the_preview_when_the_piece_moves_to_another_cell',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
        await _pump(tester, viewModel);
        final from = tester.getCenter(find.byType(Draggable<int>).first);
        final preview = find.descendant(
          of: find.byType(HexBoardView),
          matching: find.byType(Opacity),
        );
        final gesture = await tester.startGesture(from);
        await gesture.moveBy(const Offset(0, -30));
        await gesture.moveTo(boardCellCenter(tester, 0, 0));
        await tester.pump();

        // Act
        await gesture.moveTo(boardCellCenter(tester, 0, 1));
        await tester.pump();

        // Assert
        final painter =
            tester
                    .widget<CustomPaint>(
                      find.descendant(
                        of: preview,
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as HexBoardPainter;
        expect(painter.board.cells.first.r, 1);
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('should_hide_the_preview_when_the_piece_leaves_the_board', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);
      final from = tester.getCenter(find.byType(Draggable<int>).first);
      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveTo(boardCellCenter(tester, 0, 0));
      await tester.pump();

      // Act
      await gesture.moveTo(from);
      await tester.pump();

      // Assert
      expect(
        find.descendant(
          of: find.byType(HexBoardView),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('should_hide_the_preview_when_the_piece_is_dropped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);
      final from = tester.getCenter(find.byType(Draggable<int>).first);
      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveTo(boardCellCenter(tester, 0, 0));
      await tester.pump();

      // Act
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.descendant(
          of: find.byType(HexBoardView),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('should_not_place_the_piece_when_it_is_dropped_off_the_board', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(panel: _trayPanel()));
      await _pump(tester, viewModel);
      final from = tester.getCenter(find.byType(Draggable<int>).first);
      final boardRect = tester.getRect(find.byType(HexBoardView));

      // Act
      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
      await gesture.moveTo(boardRect.topLeft + const Offset(2, 2));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.played, isEmpty);
    });
  });

  group('board gestures', () {
    testWidgets('should_play_a_tap_when_a_cell_is_tapped', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 1);

      // Assert
      expect(viewModel.played, [const TapCell(0, 1)]);
    });

    testWidgets('should_play_the_pile_when_its_top_chip_is_tapped', (
      tester,
    ) async {
      // Arrange
      final board = BoardView([
        const CellView(q: 0, r: 0),
        const CellView(q: 0, r: 1),
        const CellView(
          q: 0,
          r: 2,
          layers: ['red', 'blue', 'red', 'blue', 'red', 'blue'],
        ),
      ], cellsCanStack: true);
      final viewModel = FakeGameViewModel(buildState(board: board));
      await _pump(tester, viewModel);
      final rect = tester.getRect(find.byType(HexBoardView));
      final layout = HexBoardPainter.layoutFor(board, rect.size);
      // A point of the top chip that lies over the cell above the pile.
      final rise = layout.size * HexBoardPainter.chipStep * 5;
      final chip =
          rect.topLeft +
          layout.centerOf(0, 2) -
          Offset(0, rise) +
          Offset(-0.566, -0.5) * layout.size;
      final plain = layout.hexAt(chip - rect.topLeft);

      // Act
      await tester.tapAt(chip);
      await tester.pump();

      // Assert
      expect(plain, (0, 1));
      expect(viewModel.played, [const TapCell(0, 2)]);
    });

    testWidgets('should_not_play_when_the_tap_is_outside_every_cell', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);
      final rect = tester.getRect(find.byType(HexBoardView));

      // Act
      await tester.tapAt(rect.bottomRight - const Offset(1, 1));
      await tester.pump();

      // Assert
      expect(viewModel.played, isEmpty);
    });

    final directions = {
      'east': (0.0, const Offset(300, 0)),
      'south_east': (60.0, Offset.fromDirection(math.pi / 3, 300)),
      'south_west': (120.0, Offset.fromDirection(2 * math.pi / 3, 300)),
      'west': (180.0, const Offset(-300, 0)),
      'north_west': (240.0, Offset.fromDirection(-2 * math.pi / 3, 300)),
      'north_east': (300.0, Offset.fromDirection(-math.pi / 3, 300)),
    };
    for (final entry in directions.entries) {
      testWidgets('should_play_a_${entry.key}_swipe_when_board_is_flung', (
        tester,
      ) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState());
        await _pump(tester, viewModel);
        final (degrees, offset) = entry.value;

        // Act
        await tester.fling(find.byType(HexBoardView), offset, 1500);
        await tester.pumpAndSettle();

        // Assert
        final swipe = viewModel.played.single as Swipe;
        // East may come out as just below a full turn: compare around the
        // circle.
        final off = (swipe.angleRadians * 180 / math.pi - degrees + 540) % 360;
        expect(off - 180, closeTo(0, 8));
      });
    }

    testWidgets('should_not_play_a_swipe_when_the_drag_is_too_slow', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      await tester.timedDrag(
        find.byType(HexBoardView),
        const Offset(60, 0),
        const Duration(seconds: 2),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.played, isEmpty);
    });

    testWidgets('should_show_the_message_when_a_move_won_points', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      viewModel.emit(
        buildState(
          score: 300,
          message: const Optional.of(
            GameMessageView('message.pointsGained', args: {'points': 300}),
          ),
        ),
      );
      await tester.pump();

      // Assert
      expect(find.text('+300 POINTS'), findsOneWidget);
    });

    testWidgets('should_ignore_taps_when_the_game_is_paused', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(paused: true));
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byType(HexBoardView), warnIfMissed: false);
      await tester.pump();

      // Assert
      expect(viewModel.played, isEmpty);
    });

    testWidgets('should_fit_hexa_fit_15_inside_the_board_area', (tester) async {
      // Arrange
      final board = BoardView([
        for (final (q, r) in hexaFit15Figure) CellView(q: q, r: r),
      ]);
      final viewModel = FakeGameViewModel(
        buildState(board: board, panel: _trayPanel(pieces: 8)),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      final area = tester.getRect(find.byType(HexBoardView));
      final layout = HexLayout.fitting(hexaFit15Figure, area.size);
      for (final (q, r) in hexaFit15Figure) {
        for (final corner in layout.cornersOf(q, r)) {
          final onScreen = area.topLeft + corner;
          expect(onScreen.dx, inInclusiveRange(area.left - 1e-6, area.right));
          expect(onScreen.dy, inInclusiveRange(area.top - 1e-6, area.bottom));
        }
      }
      expect(layout.size, greaterThan(10));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should_tap_a_far_cell_when_figure_is_hexa_fit_15', (
      tester,
    ) async {
      // Arrange
      final board = BoardView([
        for (final (q, r) in hexaFit15Figure) CellView(q: q, r: r),
      ]);
      final viewModel = FakeGameViewModel(buildState(board: board));
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 8, 2);
      await tapBoardCell(tester, 2, 8);

      // Assert
      expect(viewModel.played, [const TapCell(8, 2), const TapCell(2, 8)]);
    });
  });

  group('launch', () {
    testWidgets('should_start_the_level_when_launch_is_a_new_game', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(
        tester,
        viewModel,
        launch: const StartNewGame(Optional.of(_level)),
      );

      // Assert
      expect(viewModel.started, [const Optional.of(_level)]);
      expect(viewModel.continued, 0);
    });

    testWidgets('should_continue_the_saved_game_when_launch_is_continue', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(tester, viewModel, launch: const ContinueSavedGame());

      // Assert
      expect(viewModel.continued, 1);
      expect(viewModel.started, isEmpty);
    });

    testWidgets('should_start_nothing_when_the_game_is_already_running', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(viewModel.started, isEmpty);
      expect(viewModel.continued, 0);
    });

    testWidgets('should_show_a_spinner_when_the_game_is_loading', (
      tester,
    ) async {
      // Arrange
      final viewModel = _SlowStartViewModel(buildState());

      // Act
      await _pump(
        tester,
        viewModel,
        launch: const StartNewGame(Optional.empty()),
        settle: false,
      );

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(HexBoardView), findsNothing);
      viewModel.finish();
      await tester.pumpAndSettle();
      expect(find.byType(HexBoardView), findsOneWidget);
    });

    testWidgets('should_show_the_saved_game_error_when_there_is_none', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..continueFailure = const AppError.noActiveGame();

      // Act
      await _pump(tester, viewModel, launch: const ContinueSavedGame());

      // Assert
      expect(find.text('There is no saved game.'), findsOneWidget);
      expect(find.byType(HexBoardView), findsNothing);
    });

    testWidgets('should_offer_no_retry_when_the_saved_game_is_unreadable', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..continueFailure = AdapterErrors.unreadableData;

      // Act
      await _pump(tester, viewModel, launch: const ContinueSavedGame());

      // Assert
      expect(find.text('The saved data could not be read.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(viewModel.continued, 1);
    });

    testWidgets(
      'should_offer_no_retry_when_the_code_matches_with_a_new_message',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState())
          ..continueFailure = AppError(
            AdapterErrors.unreadableData.code,
            'Another explanation.',
          );

        // Act
        await _pump(tester, viewModel, launch: const ContinueSavedGame());

        // Assert
        expect(find.text('Retry'), findsNothing);
      },
    );

    testWidgets('should_offer_no_retry_when_there_is_no_saved_game', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..continueFailure = const AppError.noActiveGame();

      // Act
      await _pump(tester, viewModel, launch: const ContinueSavedGame());

      // Assert
      expect(find.text('There is no saved game.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets(
      'should_offer_retry_when_the_saved_game_fails_for_another_reason',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState())
          ..continueFailure = const AppError.storageUnavailable();

        // Act
        await _pump(tester, viewModel, launch: const ContinueSavedGame());

        // Assert
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets('should_offer_retry_when_a_new_game_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..startFailure = AdapterErrors.unreadableData;

      // Act
      await _pump(
        tester,
        viewModel,
        launch: const StartNewGame(Optional.of(_level)),
      );

      // Assert
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('should_show_the_game_error_and_retry_when_start_fails', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..startFailure = AdapterErrors.levelNotFound;
      await _pump(
        tester,
        viewModel,
        launch: const StartNewGame(Optional.of(_level)),
      );
      viewModel.startFailure = null;

      // Act
      final errorShown = find
          .text('The game could not be loaded.')
          .evaluate()
          .isNotEmpty;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Assert
      expect(errorShown, isTrue);
      expect(find.byType(HexBoardView), findsOneWidget);
      expect(viewModel.started, hasLength(2));
    });
  });

  group('pause', () {
    testWidgets('should_show_the_pause_menu_when_pause_is_tapped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.paused, 1);
      expect(find.text('PAUSED'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
    });

    testWidgets('should_close_the_menu_when_resume_is_tapped', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.resumed, 1);
      expect(find.text('PAUSED'), findsNothing);
    });

    testWidgets('should_start_the_level_again_when_restart_is_tapped', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(levelId: const Optional.of(_level), paused: true),
      );
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.text('Restart'));
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.started, [const Optional.of(_level)]);
    });

    testWidgets('should_leave_when_exit_is_tapped_in_the_pause_menu', (
      tester,
    ) async {
      // Arrange
      var left = 0;
      final viewModel = FakeGameViewModel(buildState(paused: true));
      await _pump(tester, viewModel, onExit: () => left++);

      // Act
      await tester.tap(find.text('Exit to menu'));
      await tester.pumpAndSettle();

      // Assert
      expect(left, 1);
    });

    testWidgets('should_show_the_pause_menu_when_a_saved_game_is_restored', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(paused: true));

      // Act
      await _pump(tester, viewModel, launch: const ContinueSavedGame());

      // Assert
      expect(find.text('PAUSED'), findsOneWidget);
    });

    testWidgets('should_show_the_variant_hint_when_the_game_is_paused', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(gameId: 'hexa-merge', paused: true),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      expect(
        find.text('Slide in 6 directions and merge equal numbers'),
        findsOneWidget,
      );
    });

    testWidgets('should_pause_the_game_when_the_app_goes_to_the_background', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      // Frames stop in the background: bring the app back to see the menu.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.paused, 1);
      expect(find.text('PAUSED'), findsOneWidget);
    });

    testWidgets('should_pause_only_once_when_the_app_hides_and_then_pauses', (
      tester,
    ) async {
      // Arrange
      final gate = Completer<void>();
      final viewModel = FakeGameViewModel(buildState())
        ..pauseGate = gate.future;
      await _pump(tester, viewModel);

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      gate.complete();
      await tester.pump();

      // Assert
      expect(viewModel.paused, 1);
    });

    testWidgets('should_not_crash_when_pausing_in_the_background_throws', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..pauseThrows = StateError('device gone');
      await _pump(tester, viewModel);

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
      expect(viewModel.paused, 1);
    });

    testWidgets(
      'should_be_paused_when_the_app_was_hidden_while_the_game_loaded',
      (tester) async {
        // Arrange
        final gate = Completer<void>();
        final viewModel = FakeGameViewModel(buildState())
          ..startGate = gate.future;
        await _pump(
          tester,
          viewModel,
          launch: const StartNewGame(Optional.empty()),
          settle: false,
        );

        // Act
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        gate.complete();
        await tester.pump();
        await tester.pump();

        // Assert
        expect(viewModel.paused, 1);
        expect(viewModel.state.paused, isTrue);
      },
    );

    testWidgets('should_not_pause_when_the_app_was_not_hidden_while_loading', (
      tester,
    ) async {
      // Arrange
      final gate = Completer<void>();
      final viewModel = FakeGameViewModel(buildState())
        ..startGate = gate.future;
      await _pump(
        tester,
        viewModel,
        launch: const StartNewGame(Optional.empty()),
        settle: false,
      );

      // Act
      gate.complete();
      await tester.pump();
      await tester.pump();

      // Assert
      expect(viewModel.paused, 0);
    });

    testWidgets(
      'should_pause_again_when_a_failed_pause_is_followed_by_another',
      (tester) async {
        // Arrange
        final viewModel = FakeGameViewModel(buildState())
          ..pauseThrows = StateError('device gone');
        await _pump(tester, viewModel);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        viewModel.pauseThrows = null;

        // Act
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        // Assert
        expect(viewModel.paused, 2);
      },
    );

    testWidgets('should_not_pause_again_when_the_game_is_already_paused', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState(paused: true));
      await _pump(tester, viewModel);

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.paused, 0);
    });

    testWidgets('should_not_pause_when_the_game_is_over', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(outcome: GameOutcome.defeat),
      );
      await _pump(tester, viewModel);

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.paused, 0);
    });

    testWidgets('should_pause_the_game_when_the_screen_is_closed', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel);

      // Act
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      // Assert
      expect(viewModel.paused, 1);
    });
  });

  group('end of the game', () {
    testWidgets('should_report_the_result_once_when_the_game_is_won', (
      tester,
    ) async {
      // Arrange
      final results = <GameResult>[];
      final result = buildResult();
      final viewModel = FakeGameViewModel(buildState())
        ..onPlay = (_) => buildState(
          outcome: GameOutcome.victory,
          result: Optional.of(result),
        );
      await _pump(tester, viewModel, onFinished: results.add);

      // Act
      await tapBoardCell(tester, 0, 0);
      viewModel.emit(viewModel.state);
      await tester.pump();

      // Assert
      expect(results, [result]);
    });

    testWidgets('should_report_nothing_when_the_game_goes_on', (tester) async {
      // Arrange
      final results = <GameResult>[];
      final viewModel = FakeGameViewModel(buildState())
        ..onPlay = (_) => buildState(moves: 1);
      await _pump(tester, viewModel, onFinished: results.add);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(results, isEmpty);
    });

    testWidgets('should_report_again_when_a_new_game_ends_after_a_restart', (
      tester,
    ) async {
      // Arrange
      final results = <GameResult>[];
      final result = buildResult();
      final viewModel = FakeGameViewModel(buildState());
      await _pump(tester, viewModel, onFinished: results.add);
      viewModel.emit(
        buildState(outcome: GameOutcome.defeat, result: Optional.of(result)),
      );
      await tester.pumpAndSettle();
      viewModel.emit(buildState());
      await tester.pump();

      // Act
      viewModel.emit(
        buildState(outcome: GameOutcome.defeat, result: Optional.of(result)),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(results, [result, result]);
    });
  });

  group('rejected moves', () {
    testWidgets('should_tell_why_when_the_game_refuses_a_move', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = const AppError('cell-not-empty', 'The cell is taken.');
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.text('That cell is already taken.'), findsOneWidget);
      expect(find.text('That move is not allowed.'), findsNothing);
    });

    testWidgets('should_tell_why_in_spanish_when_the_game_refuses_a_slide', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = const AppError('nothing-moves', 'Nothing would move.');
      await _pump(tester, viewModel, locale: const Locale('es'));

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.text('Nada se mueve en esa dirección.'), findsOneWidget);
    });

    testWidgets('should_tell_why_when_a_piece_does_not_fit', (tester) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = const AppError('piece-does-not-fit', 'No fit.');
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.text('That piece does not fit there.'), findsOneWidget);
    });

    testWidgets('should_tell_why_when_undo_has_nothing_to_undo', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(showUndo: true, canUndo: true),
      )..undoFailure = const AppError('nothing-to-undo', 'Nothing.');
      await _pump(tester, viewModel);

      // Act
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();

      // Assert
      expect(find.text('There is nothing to undo.'), findsOneWidget);
    });

    testWidgets('should_use_the_generic_text_when_the_reason_is_unknown', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = const AppError('a-new-reason', 'Something new.');
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.text('That move is not allowed.'), findsOneWidget);
    });

    testWidgets('should_tell_the_player_when_the_game_throws_on_a_move', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playThrows = StateError('device gone');
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    });

    testWidgets('should_say_nothing_when_the_gesture_is_not_a_move', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = PresentationErrors.gestureIgnored;
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.byKey(AlertLayer.cardKey), findsNothing);
    });

    testWidgets('should_say_nothing_when_another_action_is_running', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = PresentationErrors.busy;
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(find.byKey(AlertLayer.cardKey), findsNothing);
    });

    testWidgets('should_show_the_storage_text_when_the_device_cannot_save', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(buildState())
        ..playFailure = const AppError.storageUnavailable();
      await _pump(tester, viewModel);

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(
        find.text(
          'The device could not save the data. Free some space and try again.',
        ),
        findsOneWidget,
      );
    });
  });

  group('languages and layout', () {
    testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final viewModel = FakeGameViewModel(
        buildState(
          gameId: 'hexa-fit',
          showUndo: true,
          showRedo: true,
          panel: _trayPanel(pieces: 1),
        ),
      );

      // Act
      await _pump(tester, viewModel, locale: const Locale('es'));

      // Assert
      expect(find.text('HEXA FIT'), findsOneWidget);
      expect(find.byTooltip('Deshacer'), findsOneWidget);
      expect(find.byTooltip('Rehacer'), findsOneWidget);
      expect(find.byTooltip('Pausa'), findsOneWidget);
      expect(find.byTooltip('Girar en sentido horario'), findsOneWidget);
      expect(find.byTooltip('Girar en sentido antihorario'), findsOneWidget);
      expect(find.text('PUNTOS'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('es')]) {
      testWidgets(
        'should_not_overflow_when_fit_level_15_is_shown_in_${locale.languageCode}',
        (tester) async {
          // Arrange
          final board = BoardView([
            for (final (q, r) in hexaFit15Figure) CellView(q: q, r: r),
          ]);
          final viewModel = FakeGameViewModel(
            buildState(
              gameId: 'hexa-fit',
              board: board,
              panel: _trayPanel(pieces: 8),
              playedTime: const Optional.of(Duration(minutes: 12)),
              showUndo: true,
              showRedo: true,
              score: 1234567,
              moves: 123,
            ),
          );

          // Act
          await _pump(tester, viewModel, locale: locale);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'should_not_overflow_when_the_pause_menu_is_open_in_${locale.languageCode}',
        (tester) async {
          // Arrange
          final viewModel = FakeGameViewModel(
            buildState(gameId: 'hexa-merge', paused: true),
          );

          // Act
          await _pump(tester, viewModel, locale: locale);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should_meet_the_touch_target_size_when_a_tray_is_shown', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final viewModel = FakeGameViewModel(
        buildState(
          showUndo: true,
          showRedo: true,
          canUndo: true,
          canRedo: true,
          panel: _trayPanel(),
        ),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('should_tell_how_many_cells_are_filled_when_semantics_are_on', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final board = BoardView([
        const CellView(q: 0, r: 0, color: Optional.of('red')),
        const CellView(q: 1, r: 0, label: Optional.of('4')),
        const CellView(q: 0, r: 1, layers: ['blue']),
        const CellView(q: 1, r: 1),
      ]);
      final viewModel = FakeGameViewModel(buildState(board: board));

      // Act
      await _pump(tester, viewModel);

      // Assert
      final node = tester.getSemantics(find.byType(HexBoardView));
      expect(node.label, 'Game board');
      expect(node.value, '3 of 4 cells filled');
      semantics.dispose();
    });

    testWidgets('should_give_the_icon_buttons_semantic_labels', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final viewModel = FakeGameViewModel(
        buildState(showUndo: true, canUndo: true, panel: _trayPanel(pieces: 1)),
      );

      // Act
      await _pump(tester, viewModel);

      // Assert
      String described(String tooltip) {
        final data = tester
            .getSemantics(find.byTooltip(tooltip))
            .getSemanticsData();
        return '${data.label} ${data.tooltip}';
      }

      expect(described('Pause'), contains('Pause'));
      expect(described('Undo'), contains('Undo'));
      expect(described('Rotate clockwise'), contains('Rotate clockwise'));
      expect(
        described('Rotate counterclockwise'),
        contains('Rotate counterclockwise'),
      );
      semantics.dispose();
    });
  });
  group('small and landscape screens', () {
    const portrait = Size(360, 640);
    const landscape = Size(640, 360);
    final fit15 = BoardView([
      for (final (q, r) in hexaFit15Figure) CellView(q: q, r: r),
    ]);

    FakeGameViewModel full() => FakeGameViewModel(
      buildState(
        board: fit15,
        score: 1234567,
        moves: 88,
        playedTime: const Optional.of(Duration(minutes: 12, seconds: 5)),
        panel: _trayPanel(pieces: 8),
        message: const Optional.of(
          GameMessageView('message.pointsGained', args: {'points': 300}),
        ),
        showUndo: true,
        showRedo: true,
        canUndo: true,
        canRedo: true,
      ),
    );

    for (final size in [portrait, landscape]) {
      for (final scale in [1.0, 2.0]) {
        for (final locale in const [Locale('en'), Locale('es')]) {
          final name =
              '${size.width.toInt()}x${size.height.toInt()}_text_$scale'
              '_${locale.languageCode}';

          testWidgets('should_keep_the_board_usable_at_$name', (tester) async {
            // Arrange
            final viewModel = full();

            // Act
            await _pump(
              tester,
              viewModel,
              size: size,
              textScale: scale,
              locale: locale,
            );

            // Assert
            final board = tester.getSize(find.byType(HexBoardView));
            expect(board.width, greaterThanOrEqualTo(200));
            expect(board.height, greaterThanOrEqualTo(200));
            expect(tester.takeException(), isNull);
          });

          testWidgets('should_reach_the_tray_buttons_at_$name', (tester) async {
            // Arrange
            final viewModel = full();
            await _pump(
              tester,
              viewModel,
              size: size,
              textScale: scale,
              locale: locale,
            );
            final turn = find.byTooltip(
              locale.languageCode == 'es'
                  ? 'Girar en sentido horario'
                  : 'Rotate clockwise',
            );

            // Act
            await tester.ensureVisible(turn.first);
            await tester.pump();
            await tester.tap(turn.first);
            await tester.pump();

            // Assert
            expect(viewModel.played.single, isA<RotateTrayItem>());
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    for (final size in [portrait, landscape]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      // The way a piece leaves the tray towards the board: up under the
      // board, sideways beside it.
      final away = size == portrait
          ? const Offset(0, -30)
          : const Offset(-30, 0);

      testWidgets('should_place_a_dragged_piece_on_a_cell_at_$name', (
        tester,
      ) async {
        // Arrange
        final viewModel = full();
        await _pump(tester, viewModel, size: size);
        final (q, r) = hexaFit15Figure.first;
        final from = tester.getCenter(find.byType(Draggable<int>).first);
        final target = boardCellCenter(tester, q, r);

        // Act
        final gesture = await tester.startGesture(from);
        await gesture.moveBy(away);
        await tester.pump();
        await gesture.moveTo(target);
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert
        expect(viewModel.played, [PlaceTrayItem(0, q, r)]);
      });

      testWidgets('should_scroll_the_tray_with_eight_pieces_at_$name', (
        tester,
      ) async {
        // Arrange
        final viewModel = full();
        await _pump(tester, viewModel, size: size);
        final piece = find.byType(Draggable<int>).first;
        final before = tester.getCenter(piece);
        // Along the tray: sideways under the board, up and down beside it.
        final along = size == portrait
            ? const Offset(-120, 0)
            : const Offset(0, -120);

        // Act
        await tester.drag(piece, along);
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getCenter(piece), isNot(before));
        expect(viewModel.played, isEmpty);
      });
    }

    testWidgets('should_put_the_values_beside_the_board_when_landscape', (
      tester,
    ) async {
      // Arrange
      final viewModel = full();

      // Act
      await _pump(tester, viewModel, size: landscape);

      // Assert
      final board = tester.getRect(find.byType(HexBoardView));
      final points = tester.getRect(find.text('POINTS'));
      final tray = tester.getRect(find.text('PIECES').last);
      expect(points.left, greaterThanOrEqualTo(board.right));
      expect(tray.left, greaterThanOrEqualTo(board.right));
    });

    testWidgets('should_put_the_values_above_the_board_when_portrait', (
      tester,
    ) async {
      // Arrange
      final viewModel = full();

      // Act
      await _pump(tester, viewModel, size: portrait);

      // Assert
      final board = tester.getRect(find.byType(HexBoardView));
      final points = tester.getRect(find.text('POINTS'));
      final tray = tester.getRect(find.text('PIECES').last);
      expect(points.bottom, lessThanOrEqualTo(board.top));
      expect(tray.top, greaterThanOrEqualTo(board.bottom));
    });

    testWidgets('should_still_swipe_the_board_when_landscape_at_big_text', (
      tester,
    ) async {
      // Arrange
      final viewModel = full();
      await _pump(tester, viewModel, size: landscape, textScale: 2.0);

      // Act
      await tester.fling(
        find.byType(HexBoardView),
        const Offset(0, -200),
        1000,
      );
      await tester.pump();

      // Assert
      expect(viewModel.played.single, isA<Swipe>());
    });
  });
}

/// A game view model whose start waits until the test lets it finish.
class _SlowStartViewModel extends FakeGameViewModel {
  _SlowStartViewModel(super.state);

  final Completer<void> _gate = Completer<void>();

  void finish() => _gate.complete();

  @override
  Future<Result<GameScreenState, AppError>> start(
    Optional<LevelId> level,
  ) async {
    await _gate.future;
    return super.start(level);
  }
}
