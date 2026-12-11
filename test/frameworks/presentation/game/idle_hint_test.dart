import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_launch.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_tray.dart';
import 'package:hexablock_app/frameworks/presentation/game/idle_hint_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/carry.dart';
import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';

const _hint = IdleHint(
  wiggle: Optional.of(0),
  glow: [(0, 0)],
  pulseTurns: true,
);

TrayItemView _piece({bool selected = false}) => TrayItemView(
  shape: const BoardView([
    CellView(q: 0, r: 0, color: Optional.of('piece-1')),
    CellView(q: 1, r: 0, color: Optional.of('piece-1')),
  ]),
  selected: selected,
  rotatable: true,
);

PanelView _panel({bool selected = false}) => PanelView(
  tray: TrayView('tray.pieces', [_piece(selected: selected), _piece()]),
  stats: const [],
);

GameScreenState _state({
  int moves = 0,
  bool paused = false,
  bool selected = false,
  GameOutcome outcome = GameOutcome.inProgress,
}) => buildState(
  moves: moves,
  paused: paused,
  outcome: outcome,
  panel: _panel(selected: selected),
  selectedTray: selected ? const Optional.of(0) : const Optional.empty(),
);

Future<FakeGameViewModel> _open(
  WidgetTester tester, {
  GameScreenState? state,
  IdleHint hint = _hint,
}) async {
  final viewModel = FakeGameViewModel(state ?? _state())..hint = hint;
  await pumpScreen(
    tester,
    GameScreen(
      viewModel: viewModel,
      launch: const ShowRunningGame(),
      onFinished: (_) {},
      onExit: () {},
    ),
  );
  return viewModel;
}

IdleHintController _controller(WidgetTester tester) =>
    tester.widget<IdleHintScope>(find.byType(IdleHintScope)).controller;

Finder _glow() => find.byKey(const ValueKey('idle-hint'));

/// How many times the hint comes up in [total], looking every 100 ms.
Future<int> _hintsSeenIn(WidgetTester tester, Duration total) async {
  final controller = _controller(tester);
  var seen = 0;
  var showing = controller.isShowing;
  for (var passed = Duration.zero; passed < total; passed += _step) {
    await tester.pump(_step);
    if (controller.isShowing && !showing) {
      seen++;
    }
    showing = controller.isShowing;
  }
  return seen;
}

const _step = Duration(milliseconds: 100);

/// The biggest turn of any item of the tray.
double _mostTurned(WidgetTester tester) => tester
    .widgetList<Transform>(
      find.descendant(
        of: find.byType(GameTray),
        matching: find.byType(Transform),
      ),
    )
    .map((transform) => transform.transform.entry(1, 0).abs())
    .fold(0.0, (most, turn) => turn > most ? turn : most);

void main() {
  group('idle hint', () {
    testWidgets('should_show_after_five_seconds_when_nobody_touches', (
      tester,
    ) async {
      // Arrange
      await _open(tester);
      final controller = _controller(tester);

      // Act
      await tester.pump(const Duration(milliseconds: 4800));
      final early = controller.isShowing;
      await tester.pump(const Duration(milliseconds: 400));

      // Assert
      expect(early, isFalse);
      expect(controller.isShowing, isTrue);
      expect(_glow(), findsOneWidget);
    });

    testWidgets('should_draw_no_frame_when_it_waits', (tester) async {
      // Arrange
      await _open(tester);

      // Act
      await tester.pump(const Duration(seconds: 3));

      // Assert
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('should_end_by_itself_when_nobody_touches', (tester) async {
      // Arrange
      await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 200));

      // Act
      await tester.pump(const Duration(seconds: 3));

      // Assert
      expect(_controller(tester).isShowing, isFalse);
      expect(_glow(), findsNothing);
    });

    testWidgets('should_hide_when_touched', (tester) async {
      // Arrange
      await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 500));
      expect(_controller(tester).isShowing, isTrue);

      // Act: a touch on the title, far from the board
      final finger = await tester.startGesture(const Offset(180, 30));
      await tester.pump();

      // Assert
      expect(_controller(tester).isShowing, isFalse);
      expect(_glow(), findsNothing);
      await finger.up();
    });

    testWidgets('should_wait_for_quiet_again_when_the_finger_goes_up', (
      tester,
    ) async {
      // Arrange
      await _open(tester);
      final finger = await tester.startGesture(const Offset(180, 30));
      await tester.pump(const Duration(seconds: 6));
      final whileTouching = _controller(tester).isShowing;
      await finger.up();

      // Act
      await tester.pump(const Duration(seconds: 4));
      final early = _controller(tester).isShowing;
      await tester.pump(const Duration(milliseconds: 1500));

      // Assert
      expect(whileTouching, isFalse);
      expect(early, isFalse);
      expect(_controller(tester).isShowing, isTrue);
    });

    testWidgets('should_not_take_the_touch_when_it_hides', (tester) async {
      // Arrange
      final viewModel = await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 500));

      // Act: the first touch goes to the tray as if there were no hint
      await tester.tap(find.byType(Draggable<int>).first);
      await tester.pump();

      // Assert
      expect(viewModel.selected, [const Optional.of(0)]);
      expect(_controller(tester).isShowing, isFalse);
    });

    testWidgets('should_stop_after_three_when_nobody_moves', (tester) async {
      // Arrange
      await _open(tester);

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 60));

      // Assert
      expect(seen, 3);
    });

    testWidgets('should_start_again_when_a_move_is_made', (tester) async {
      // Arrange
      final viewModel = await _open(tester);
      await _hintsSeenIn(tester, const Duration(seconds: 40));

      // Act
      viewModel.emit(_state(moves: 1));
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 40));

      // Assert
      expect(seen, 3);
    });

    testWidgets('should_hide_at_once_when_a_move_is_made', (tester) async {
      // Arrange
      final viewModel = await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 500));

      // Act
      viewModel.emit(_state(moves: 1));
      await tester.pump();

      // Assert
      expect(_controller(tester).isShowing, isFalse);
    });

    testWidgets('should_not_show_when_paused', (tester) async {
      // Arrange
      await _open(tester, state: _state(paused: true));

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 20));

      // Assert
      expect(seen, 0);
    });

    testWidgets('should_not_show_when_the_game_is_over', (tester) async {
      // Arrange
      await _open(tester, state: _state(outcome: GameOutcome.defeat));

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 20));

      // Assert
      expect(seen, 0);
    });

    testWidgets('should_show_again_when_the_game_is_resumed', (tester) async {
      // Arrange
      final viewModel = await _open(tester, state: _state(paused: true));
      await _hintsSeenIn(tester, const Duration(seconds: 10));

      // Act
      viewModel.emit(_state());
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 8));

      // Assert
      expect(seen, 1);
    });

    testWidgets('should_not_show_when_a_piece_is_selected', (tester) async {
      // Arrange
      await _open(tester, state: _state(selected: true));

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 20));

      // Assert
      expect(seen, 0);
    });

    testWidgets('should_not_show_when_a_piece_is_held', (tester) async {
      // Arrange
      await _open(tester);
      final finger = await carryPiece(tester, q: 0, r: 0);

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 20));

      // Assert
      expect(seen, 0);
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('should_not_show_when_a_piece_waits_and_no_finger_is_down', (
      tester,
    ) async {
      // Arrange: the piece is let go over the board and the game has not
      // answered yet, so it stays in the hand with no finger on the screen
      final gate = Completer<void>();
      final viewModel = await _open(tester);
      viewModel.playGate = gate.future;
      final finger = await carryPiece(tester, q: 0, r: 0);
      await finger.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(carriedPiece(tester), isNotNull);

      // Act
      final whileWaiting = await _hintsSeenIn(
        tester,
        const Duration(seconds: 20),
      );
      gate.complete();
      await tester.pump();
      final afterwards = await _hintsSeenIn(
        tester,
        const Duration(seconds: 10),
      );

      // Assert: and it is looked at again once the piece is gone
      expect(whileWaiting, 0);
      expect(afterwards, 1);
    });

    testWidgets('should_not_show_when_the_board_is_animating', (tester) async {
      // Arrange
      final viewModel = await _open(tester);
      viewModel.emit(
        buildState(
          panel: _panel(),
          animation: const Optional.of(
            TurnAnimation(length: Duration(seconds: 14)),
          ),
        ),
      );
      await tester.pump();

      // Act
      final whileAnimating = await _hintsSeenIn(
        tester,
        const Duration(seconds: 12),
      );
      final afterwards = await _hintsSeenIn(
        tester,
        const Duration(seconds: 10),
      );

      // Assert: and it is looked at again once the animation is over
      expect(whileAnimating, 0);
      expect(afterwards, 1);
    });

    testWidgets('should_not_show_when_the_app_is_hidden', (tester) async {
      // Arrange
      await _open(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 30));

      // Assert
      expect(seen, 0);
    });

    testWidgets('should_show_again_when_the_app_comes_back', (tester) async {
      // Arrange
      await _open(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await _hintsSeenIn(tester, const Duration(seconds: 20));

      // Act
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 4800));
      final early = _controller(tester).isShowing;
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(early, isFalse);
      expect(_controller(tester).isShowing, isTrue);
    });

    testWidgets(
      'should_leave_no_timer_when_the_screen_closes_at_four_seconds',
      (tester) async {
        // Arrange
        await _open(tester);
        await tester.pump(const Duration(seconds: 4));

        // Act
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 30));

        // Assert: a timer left behind would fail the test, or throw here
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('should_leave_no_timer_when_the_screen_closes_while_it_shows', (
      tester,
    ) async {
      // Arrange
      await _open(tester);
      await tester.pump(const Duration(seconds: 6));

      // Act
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('should_leave_no_timer_when_a_finger_lets_go_after_closing', (
      tester,
    ) async {
      // Arrange
      await _open(tester);
      final finger = await tester.startGesture(const Offset(180, 30));
      await tester.pumpWidget(const SizedBox());

      // Act
      await finger.up();
      await tester.pump(const Duration(seconds: 30));

      // Assert
      expect(tester.takeException(), isNull);
    });

    testWidgets('should_show_nothing_when_the_game_has_no_hint', (
      tester,
    ) async {
      // Arrange
      await _open(tester, hint: IdleHint.none);

      // Act
      final seen = await _hintsSeenIn(tester, const Duration(seconds: 30));

      // Assert
      expect(seen, 0);
      expect(_glow(), findsNothing);
    });

    testWidgets('should_shake_the_item_when_animations_are_on', (tester) async {
      // Arrange
      await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 100));

      // Act
      await tester.pump(const Duration(milliseconds: 150));

      // Assert
      expect(_mostTurned(tester), greaterThan(0.05));
    });

    testWidgets('should_not_move_when_animations_are_removed', (tester) async {
      // Arrange
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 100));

      // Act
      final turns = <double>[];
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
        turns.add(_mostTurned(tester));
      }

      // Assert: it shows, and nothing is tilted or moved
      expect(_controller(tester).isShowing, isTrue);
      expect(_glow(), findsOneWidget);
      expect(turns, everyElement(0));
    });

    testWidgets('should_grow_the_turn_buttons_when_the_hint_points_at_them', (
      tester,
    ) async {
      // Arrange
      await _open(tester);
      await tester.pump(const Duration(seconds: 5, milliseconds: 100));

      // Act: the middle of their pulse
      await tester.pump(const Duration(milliseconds: 750));

      // Assert
      final grown = tester
          .widgetList<Transform>(
            find.ancestor(
              of: find.byIcon(Icons.rotate_right_rounded).first,
              matching: find.byType(Transform),
            ),
          )
          .map((transform) => transform.transform.getMaxScaleOnAxis());
      expect(grown, contains(greaterThan(1.1)));
    });
  });
}
