import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/hex_board_view.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/game_stage.dart';

/// A game where the board cannot be swiped to the right.
GameScreenState _state() => buildState(
  allowed: AllowedGestures(
    allowed: {
      for (final n in const [3, 4, 5]) Swipe.sixth(n),
    },
    refused: {
      for (final n in const [0, 1, 2]) Swipe.sixth(n),
    },
  ),
);

/// How far the pieces are from their cells.
Set<Offset> _nudges(WidgetTester tester) => {
  for (final paint in tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byType(HexBoardView),
      matching: find.byType(CustomPaint),
    ),
  ))
    if (paint.painter case final HexBoardPainter painter)
      for (final pose in painter.poses.values) pose.offset,
};

void main() {
  testWidgets('should_play_the_swipe_when_the_finger_is_34_px_away', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(HexBoardView)),
    );

    // Act
    await finger.moveBy(const Offset(-33, 0));
    final near = [...stage.game.played];
    await finger.moveBy(const Offset(-1, 0));
    final far = [...stage.game.played];
    await finger.up();
    await tester.pumpAndSettle();

    // Assert
    expect(near, isEmpty);
    expect(far, [const Swipe(math.pi)]);
    expect(stage.game.played, far);
  });

  testWidgets('should_play_the_swipe_when_it_is_slow', (tester) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();

    // Act
    await tester.timedDrag(
      find.byType(HexBoardView),
      const Offset(-60, 0),
      const Duration(seconds: 2),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(stage.game.played, [isA<Swipe>()]);
  });

  testWidgets('should_play_nothing_when_the_finger_hardly_moves', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();

    // Act
    await tester.drag(find.byType(HexBoardView), const Offset(-30, 0));
    await tester.pumpAndSettle();

    // Assert
    expect(stage.game.played, isEmpty);
  });

  testWidgets('should_swipe_once_when_the_finger_keeps_moving', (tester) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(HexBoardView)) - const Offset(100, 0),
    );

    // Act
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(20, 0));
    }
    await finger.up();

    // Assert
    expect(stage.game.played, isEmpty);
    expect(stage.heard, ['rejected']);
    expect(stage.buzzes, ['HapticFeedbackType.mediumImpact']);
    expect(stage.announced(), ['That move is not allowed.']);
    expect(find.byKey(AlertLayer.cardKey), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('should_swipe_again_when_the_finger_goes_down_again', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();

    // Act
    for (var i = 0; i < 2; i++) {
      await tester.drag(find.byType(HexBoardView), const Offset(60, 0));
      await tester.pumpAndSettle();
    }

    // Assert
    expect(stage.heard, ['rejected', 'rejected']);
  });

  testWidgets(
    'should_swipe_the_way_of_a_finger_when_another_rests_on_the_board',
    (tester) async {
      // Arrange
      final stage = GameStage(tester, _state());
      await stage.open();
      final center = tester.getCenter(find.byType(HexBoardView));
      final resting = await tester.startGesture(
        center - const Offset(100, 0),
        pointer: 8,
      );
      final swiping = await tester.startGesture(
        center + const Offset(100, 0),
        pointer: 9,
      );

      // Act
      await swiping.moveBy(const Offset(-20, 0));
      final near = [...stage.game.played];
      await swiping.moveBy(const Offset(-20, 0));
      await swiping.up();
      await resting.up();
      await tester.pumpAndSettle();

      // Assert
      expect(near, isEmpty);
      expect(stage.game.played, [const Swipe(math.pi)]);
      expect(stage.heard, isEmpty);
    },
  );

  testWidgets('should_swipe_again_when_another_finger_rests_on_the_board', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();
    final center = tester.getCenter(find.byType(HexBoardView));
    final resting = await tester.startGesture(
      center - const Offset(100, 0),
      pointer: 8,
    );

    // Act
    for (final pointer in const [9, 10]) {
      final swiping = await tester.startGesture(center, pointer: pointer);
      await swiping.moveBy(const Offset(30, 0));
      await swiping.moveBy(const Offset(30, 0));
      await swiping.up();
    }
    await resting.up();
    await tester.pumpAndSettle();

    // Assert
    expect(stage.heard, ['rejected', 'rejected']);
  });

  testWidgets('should_nudge_the_pieces_when_the_swipe_is_refused', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, _state());
    await stage.open();

    // Act
    await tester.drag(find.byType(HexBoardView), const Offset(60, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final halfway = _nudges(tester);
    await tester.pump(const Duration(milliseconds: 101));
    final after = _nudges(tester);

    // Assert
    expect(halfway.single.dx, closeTo(0.2, 0.001));
    expect(halfway.single.dy, closeTo(0, 0.001));
    expect(after, isEmpty);
  });

  testWidgets('should_nudge_the_pieces_when_the_game_itself_refuses', (
    tester,
  ) async {
    // Arrange
    final stage = GameStage(tester, buildState());
    stage.game.playFailure = AppError.rejected(
      const RejectionReason('nothing-moves'),
    );
    await stage.open();

    // Act
    await tester.drag(find.byType(HexBoardView), const Offset(60, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Assert
    expect(_nudges(tester), hasLength(1));
    expect(stage.heard, isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('should_not_nudge_when_the_phone_removes_animations', (
    tester,
  ) async {
    // Arrange
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final stage = GameStage(tester, _state());
    await stage.open();

    // Act
    await tester.drag(find.byType(HexBoardView), const Offset(60, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Assert
    expect(_nudges(tester), isEmpty);
    expect(stage.heard, ['rejected']);
  });
}
